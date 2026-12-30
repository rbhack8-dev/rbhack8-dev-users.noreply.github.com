import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2";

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
 * NIDRAQUELL Razorpay Webhook Handler
 *
 * Verifies `X-Razorpay-Signature` HMAC-SHA256 using `RAZORPAY_WEBHOOK_SECRET`
 * before processing renewal, cancellation, grace-period, expiry, or failure events.
 */
Deno.serve(async (req: Request) => {
  if (req.method !== "POST") {
    return new Response("Method Not Allowed", { status: 405 });
  }

  const webhookSecret = Deno.env.get("RAZORPAY_WEBHOOK_SECRET") ?? "";
  if (!webhookSecret) {
    return new Response(
      JSON.stringify({ error: "Webhook secret not configured." }),
      { status: 503, headers: { "Content-Type": "application/json" } },
    );
  }

  const signature = req.headers.get("X-Razorpay-Signature") ?? "";
  const rawBody = await req.text();
  const expected = await hmacSha256Hex(webhookSecret, rawBody);

  if (!signature || !timingSafeEqual(expected, signature)) {
    return new Response(
      JSON.stringify({ error: "Invalid webhook signature." }),
      { status: 401, headers: { "Content-Type": "application/json" } },
    );
  }

  let payload: Record<string, any>;
  try {
    payload = JSON.parse(rawBody);
  } catch {
    return new Response(JSON.stringify({ error: "Invalid JSON" }), { status: 400 });
  }

  const event: string = payload.event ?? "unknown";
  const subEntity = payload?.payload?.subscription?.entity;
  const paymentEntity = payload?.payload?.payment?.entity;
  const subscriptionId: string | undefined =
    subEntity?.id ?? paymentEntity?.subscription_id;
  const userId: string | undefined =
    subEntity?.notes?.user_id ?? paymentEntity?.notes?.user_id;
  const planCode: string | undefined =
    subEntity?.notes?.plan_code ?? paymentEntity?.notes?.plan_code;
  const eventId: string =
    req.headers.get("X-Razorpay-Event-Id") ??
    paymentEntity?.id ??
    `${event}_${subscriptionId ?? Date.now()}`;

  const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
  const adminClient = createClient(supabaseUrl, serviceRoleKey);

  if (!userId) {
    return new Response(JSON.stringify({ received: true, skipped: "no_user_id" }), {
      status: 200,
      headers: { "Content-Type": "application/json" },
    });
  }

  const now = new Date();
  let statusUpdate: Record<string, unknown> | null = null;

  switch (event) {
    case "subscription.activated":
    case "subscription.charged": {
      const endSec = subEntity?.current_end;
      const periodEnd = endSec
        ? new Date(endSec * 1000)
        : new Date(now.getTime() + 90 * 24 * 60 * 60 * 1000);
      statusUpdate = {
        status: "active",
        plan_code: planCode === "premium" ? "premium" : "standard",
        provider: "razorpay",
        provider_subscription_id: subscriptionId ?? null,
        current_period_end: periodEnd.toISOString(),
        grace_period_ends_at: null,
        auto_renewing: true,
        cancel_at_period_end: false,
        last_verified_at: now.toISOString(),
      };
      break;
    }
    case "subscription.pending":
    case "payment.failed": {
      // Grant a 3-day grace window while Razorpay retries payment
      const graceEnd = new Date(now.getTime() + 3 * 24 * 60 * 60 * 1000);
      statusUpdate = {
        status: "past_due",
        grace_period_ends_at: graceEnd.toISOString(),
        last_verified_at: now.toISOString(),
      };
      break;
    }
    case "subscription.cancelled": {
      statusUpdate = {
        cancel_at_period_end: true,
        auto_renewing: false,
        last_verified_at: now.toISOString(),
      };
      break;
    }
    case "subscription.halted":
    case "subscription.completed": {
      statusUpdate = {
        status: "expired",
        auto_renewing: false,
        grace_period_ends_at: null,
        last_verified_at: now.toISOString(),
      };
      break;
    }
  }

  if (statusUpdate) {
    await adminClient
      .from("subscriptions")
      .update(statusUpdate)
      .eq("user_id", userId);
  }

  await adminClient.from("payment_events").upsert(
    {
      user_id: userId,
      provider: "razorpay",
      provider_event_id: eventId,
      event_type: event,
      amount_minor: paymentEntity?.amount ?? null,
      currency: paymentEntity?.currency ?? "INR",
      status: "processed",
      payload: { event, subscription_id: subscriptionId ?? null },
    },
    { onConflict: "provider,provider_event_id" },
  );

  return new Response(
    JSON.stringify({ received: true, event }),
    { status: 200, headers: { "Content-Type": "application/json" } },
  );
});
