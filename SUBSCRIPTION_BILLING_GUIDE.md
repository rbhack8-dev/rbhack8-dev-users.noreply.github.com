# NIDRAQUELL Razorpay Subscription & Billing Guide (Phase 13)

> **Experimental Pricing Notice:** Prices shown in Phase 13 (`₹0` Free, `₹499 / 90 days` Standard, `₹999 / 90 days` Premium) are **proposals, not final approved prices**. All Razorpay Plan IDs, prices, billing windows, and entitlement limits are configurable server-side in `public.subscription_plans`.

> **Store Policy Note:** Before releasing digital subscriptions on app stores, confirm eligibility under each store's current alternative/external billing policies for your target countries (e.g., India).

---

## 1. Pricing Proposal Comparison

| Proposal | Effective Monthly Cost | Effective 90-Day Cost | Effective Annual Cost | Notes |
| --- | ---: | ---: | ---: | --- |
| **Standard (90-day)** | ~₹166.33/mo | **₹499 / 90 days** | ~₹2,024/yr | Aligned directly with the 90-day NIDRAQUELL course. Lower upfront barrier than annual. |
| **Premium (90-day)** | ~₹333.00/mo | **₹999 / 90 days** | ~₹4,051/yr | Full sound library, offline playback (where licensed), advanced insights & higher AI limits. |
| **Earlier Monthly** | **₹199/mo** | ₹597 / 90 days | ₹2,388/yr | Higher monthly churn risk; Standard 90-day saves ~16.4% vs 3 monthly payments. |
| **Earlier Annual** | ~₹124.92/mo | ~₹369.62 / 90 days | **₹1,499/yr** | Lowest per-day cost, highest upfront commitment; consider post-Day 90 retention tier. |

---

## 2. Razorpay Architecture

NIDRAQUELL uses **server-verified Razorpay Subscriptions**:

1. **Flutter SDK:** `razorpay_flutter` launches Razorpay Checkout using a `subscription_id` created on the server.
2. **Edge Function `razorpay-billing` (`verify_jwt: true`):**
   - `create_subscription` → calls `POST https://api.razorpay.com/v1/subscriptions` using server-side `RAZORPAY_KEY_ID` + `RAZORPAY_KEY_SECRET`.
   - `verify_payment` → validates `HMAC-SHA256(razorpay_payment_id + "|" + razorpay_subscription_id, RAZORPAY_KEY_SECRET)` in constant time before activating `public.subscriptions` and recording `public.payment_events`.
   - `sync_status` → refreshes the caller's verified entitlement.
3. **Edge Function `razorpay-webhook` (`verify_jwt: false`):**
   - Validates `X-Razorpay-Signature` using `RAZORPAY_WEBHOOK_SECRET`.
   - Handles: `subscription.activated`, `subscription.charged` (renewal), `subscription.pending` / `payment.failed` (3-day grace window), `subscription.cancelled`, `subscription.halted`, `subscription.completed`.
4. **Zero Client Trust:** Clients have `SELECT`-only access on `public.subscriptions` and `public.payment_events`. `INSERT/UPDATE/DELETE` are revoked from `anon` and `authenticated`.

---

## 3. Required Server Secrets (Never in Flutter)

Add these in **Supabase Dashboard → Edge Functions → Secrets**:

- `RAZORPAY_KEY_ID` (test mode: `rzp_test_...`)
- `RAZORPAY_KEY_SECRET` (**server only — never in `.env.json` or Flutter**)
- `RAZORPAY_WEBHOOK_SECRET` (configured when creating the webhook in Razorpay Dashboard)

---

## 4. Razorpay Dashboard Setup

1. **Plans:** Dashboard → Subscriptions → Plans → create 90-day plans for Standard (`₹499`) and Premium (`₹999`). Update `public.subscription_plans.razorpay_plan_id` with the real `plan_...` IDs.
2. **Webhook URL:** Dashboard → Settings → Webhooks → Add Webhook:
   - URL: `https://yrhkmiwprgveztxosfss.supabase.co/functions/v1/razorpay-webhook`
   - Events: `subscription.activated`, `subscription.charged`, `subscription.pending`, `subscription.cancelled`, `subscription.halted`, `subscription.completed`, `payment.failed`
   - Save the webhook secret as `RAZORPAY_WEBHOOK_SECRET` in Supabase.
3. **Remove Legacy Edge Function (if still listed):**
   - Supabase Dashboard → Edge Functions → `billing-verify` → Delete function.

---

## 5. Sandbox / Test Mode

Use **Razorpay Test Mode** (`rzp_test_...`) with Razorpay's official test cards / test UPI ID (`success@razorpay` / `failure@razorpay`) to verify checkout, signature verification, failed-payment grace period, cancellation, and renewals.
