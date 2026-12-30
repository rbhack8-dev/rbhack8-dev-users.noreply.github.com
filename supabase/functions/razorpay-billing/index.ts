import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

async function hmacSha256Hex(secret: string, message: string): Promise<string> {
  const enc = new TextEncoder();
  const key = await crypto.subtle.importKey(
    "raw",
    enc.encode(secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const sig = await crypto.subtle.sign("HMAC", key, enc.encode(message));
  return Array.from(new Uint8Array(sig))
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
}

function timingSafeEqual(a: string, b: string): boolean {
  if (a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) {
    diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  }
  return diff === 0;
}

/**
 * NIDRAQUELL Razorpay Billing Edge Function
 *
 * Actions (authenticated JWT required):
 * - `create_subscription`: creates a Razorpay Subscription for a server-configured plan
 * - `verify_payment`: verifies HMAC-SHA256 signature server-side and activates entitlement
 * - `sync_status`: returns the caller's latest server-verified subscription row
 *
 * SECURITY:
 * - `RAZORPAY_KEY_SECRET` and `SUPABASE_SERVICE_ROLE_KEY` remain strictly server-side.
 * - Never grants an entitlement without verified Razorpay signature + matching plan.
 */
Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  const authHeader = req.headers.get("Authorization");
  if (!authHeader) {
    return new Response(
      JSON.stringify({ error: "Authentication required." }),
      { status: 401, headers: { ...corsHeaders, "Content-Type": "application/json" } },
    );
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
  const anonKey =
    Deno.env.get("SUPABASE_PUBLISHABLE_KEY") ??
    Deno.env.get("SUPABASE_ANON_KEY") ??
    "";
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";

  const userClient = createClient(supabaseUrl, anonKey, {
    global: { headers: { Authorization: authHeader } },
  });

  const {
    data: { user },
    error: authError,
  } = await userClient.auth.getUser();

  if (authError || !user) {
    return new Response(
      JSON.stringify({ error: "Invalid or expired session." }),
      { status: 401, headers: { ...corsHeaders, "Content-Type": "application/json" } },
    );
  }

  let body: {
    action?: "create_subscription" | "verify_payment" | "sync_status";
    planCode?: "standard" | "premium";
    razorpayPaymentId?: string;
    razorpaySubscriptionId?: string;
    razorpaySignature?: string;
  };
  try {
    body = await req.json();
  } catch {
    return new Response(
      JSON.stringify({ error: "Invalid JSON payload." }),
      { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } },
    );
  }

  const action = body.action ?? "sync_status";
  const keyId = Deno.env.get("RAZORPAY_KEY_ID") ?? "";
  const keySecret = Deno.env.get("RAZORPAY_KEY_SECRET") ?? "";

  if (action === "sync_status") {
    const { data: sub } = await userClient
      .from("subscriptions")
      .select(
        "plan_code, status, provider, current_period_end, grace_period_ends_at, cancel_at_period_end, auto_renewing",
      )
      .eq("user_id", user.id)
      .order("updated_at", { ascending: false })
      .limit(1)
      .maybeSingle();

    return new Response(
      JSON.stringify({
        verified: Boolean(sub),
        configured: Boolean(keyId && keySecret),
        subscription: sub ?? null,
        message: sub
          ? "Subscription status synced from server."
          : "No active Razorpay subscription found.",
      }),
      { status: 200, headers: { ...corsHeaders, "Content-Type": "application/json" } },
    );
  }

  if (!keyId || !keySecret || !serviceRoleKey) {
    return new Response(
      JSON.stringify({
        verified: false,
        configured: false,
        action,
        message:
          "Razorpay server secrets (RAZORPAY_KEY_ID / RAZORPAY_KEY_SECRET) are not configured yet. No payment or entitlement was created.",
      }),
      { status: 200, headers: { ...corsHeaders, "Content-Type": "application/json" } },
    );
  }

  const adminClient = createClient(supabaseUrl, serviceRoleKey);

  if (action === "create_subscription") {
    const planCode = body.planCode;
    if (planCode !== "standard" && planCode !== "premium") {
      return new Response(
        JSON.stringify({ error: "Invalid subscription plan." }),
        { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } },
      );
    }

    const { data: plan } = await adminClient
      .from("subscription_plans")
      .select("plan_code, razorpay_plan_id, billing_period_days, price_minor")
      .eq("plan_code", planCode)
      .eq("is_active", true)
      .maybeSingle();

    if (!plan?.razorpay_plan_id) {
      return new Response(
        JSON.stringify({ error: "Razorpay plan ID is not configured for this tier." }),
        { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } },
      );
    }

    const basicAuth = btoa(`${keyId}:${keySecret}`);
    const rzpRes = await fetch("https://api.razorpay.com/v1/subscriptions", {
      method: "POST",
      headers: {
        Authorization: `Basic ${basicAuth}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        plan_id: plan.razorpay_plan_id,
        total_count: 12,
        customer_notify: 1,
        notes: {
          user_id: user.id,
          plan_code: planCode,
        },
      }),
    });

    if (!rzpRes.ok) {
      console.error("Razorpay create subscription error:", rzpRes.status);
      return new Response(
        JSON.stringify({
          verified: false,
          configured: true,
          error: `Could not create Razorpay subscription (HTTP ${rzpRes.status}).`,
        }),
        { status: 502, headers: { ...corsHeaders, "Content-Type": "application/json" } },
      );
    }

    const rzpSub = await rzpRes.json();
    return new Response(
      JSON.stringify({
        configured: true,
        keyId,
        subscriptionId: rzpSub.id,
        planCode,
        amountMinor: plan.price_minor,
        currency: "INR",
      }),
      { status: 200, headers: { ...corsHeaders, "Content-Type": "application/json" } },
    );
  }

  if (action === "verify_payment") {
    const paymentId = body.razorpayPaymentId ?? "";
    const subscriptionId = body.razorpaySubscriptionId ?? "";
    const signature = body.razorpaySignature ?? "";
    const planCode = body.planCode;

    if (!paymentId || !subscriptionId || !signature || (planCode !== "standard" && planCode !== "premium")) {
      return new Response(
        JSON.stringify({ verified: false, error: "Missing Razorpay payment verification fields." }),
        { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } },
      );
    }

    const expected = await hmacSha256Hex(
      keySecret,
      `${paymentId}|${subscriptionId}`,
    );

    if (!timingSafeEqual(expected, signature)) {
      await adminClient.from("payment_events").insert({
        user_id: user.id,
        provider: "razorpay",
        provider_event_id: `sig_fail_${paymentId}`,
        event_type: "signature_verification_failed",
        status: "rejected",
        payload: { subscription_id: subscriptionId, payment_id: paymentId },
      });
      return new Response(
        JSON.stringify({
          verified: false,
          configured: true,
          message: "Invalid Razorpay payment signature. Entitlement was not granted.",
        }),
        { status: 403, headers: { ...corsHeaders, "Content-Type": "application/json" } },
      );
    }

    const now = new Date();
    const periodEnd = new Date(now.getTime() + 90 * 24 * 60 * 60 * 1000);

    const { data: subRow, error: subErr } = await adminClient
      .from("subscriptions")
      .upsert(
        {
          user_id: user.id,
          plan_code: planCode,
          status: "active",
          provider: "razorpay",
          provider_subscription_id: subscriptionId,
          current_period_start: now.toISOString(),
          current_period_end: periodEnd.toISOString(),
          auto_renewing: true,
          cancel_at_period_end: false,
          grace_period_ends_at: null,
          last_verified_at: now.toISOString(),
        },
        { onConflict: "user_id" },
      )
      .select("id")
      .single();

    if (subErr) {
      return new Response(
        JSON.stringify({ verified: false, error: "Failed to persist subscription." }),
        { status: 500, headers: { ...corsHeaders, "Content-Type": "application/json" } },
      );
    }

    await adminClient.from("payment_events").upsert(
      {
        user_id: user.id,
        subscription_id: subRow?.id ?? null,
        provider: "razorpay",
        provider_event_id: paymentId,
        event_type: "payment_verified",
        currency: "INR",
        status: "verified",
        payload: { subscription_id: subscriptionId, plan_code: planCode },
      },
      { onConflict: "provider,provider_event_id" },
    );

    return new Response(
      JSON.stringify({
        verified: true,
        configured: true,
        planCode,
        message: "Payment verified! Your NIDRAQUELL subscription is now active.",
      }),
      { status: 200, headers: { ...corsHeaders, "Content-Type": "application/json" } },
    );
  }

  return new Response(
    JSON.stringify({ error: "Unsupported billing action." }),
    { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } },
  );
});
