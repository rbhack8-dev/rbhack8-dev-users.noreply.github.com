-- SOMNIVA Phase 12: Secure Gemini AI Sleep Coach
--
-- Adds:
--   * `public.ai_rate_limits` — per-user rolling window rate limiting
--   * `public.ai_audit_logs`  — privacy-aware safety/outcome logs (NO raw text or PII)
--
-- Keeps `public.ai_conversations` as private RLS-protected chat history.
-- Gemini API key remains strictly server-side in Edge Function secrets.

create table if not exists public.ai_rate_limits (
  user_id uuid not null references auth.users(id) on delete cascade,
  window_start timestamptz not null,
  request_count integer not null default 0 check (request_count >= 0),
  updated_at timestamptz not null default now(),
  primary key (user_id, window_start)
);

alter table public.ai_rate_limits enable row level security;
revoke all on table public.ai_rate_limits from anon, authenticated;
grant select, insert, update on table public.ai_rate_limits to authenticated;

drop policy if exists ai_rate_limits_select_own_or_admin on public.ai_rate_limits;
create policy ai_rate_limits_select_own_or_admin
  on public.ai_rate_limits for select
  to authenticated
  using ((select auth.uid()) = user_id or (select app_internal.is_admin()));

drop policy if exists ai_rate_limits_insert_own on public.ai_rate_limits;
create policy ai_rate_limits_insert_own
  on public.ai_rate_limits for insert
  to authenticated
  with check ((select auth.uid()) = user_id);

drop policy if exists ai_rate_limits_update_own on public.ai_rate_limits;
create policy ai_rate_limits_update_own
  on public.ai_rate_limits for update
  to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create table if not exists public.ai_audit_logs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users(id) on delete set null,
  topic_category text not null default 'unknown',
  outcome text not null check (
    outcome in (
      'allowed',
      'refused_off_topic',
      'refused_medical',
      'refused_injection',
      'refused_secret_request',
      'rate_limited',
      'output_blocked',
      'unconfigured_fallback',
      'provider_error'
    )
  ),
  latency_ms integer not null default 0 check (latency_ms >= 0),
  created_at timestamptz not null default now()
);

create index if not exists idx_ai_audit_logs_user_created
  on public.ai_audit_logs (user_id, created_at desc);

alter table public.ai_audit_logs enable row level security;
revoke all on table public.ai_audit_logs from anon, authenticated;
grant insert on table public.ai_audit_logs to authenticated;
grant select on table public.ai_audit_logs to authenticated;

drop policy if exists ai_audit_logs_insert_own on public.ai_audit_logs;
create policy ai_audit_logs_insert_own
  on public.ai_audit_logs for insert
  to authenticated
  with check ((select auth.uid()) = user_id);

drop policy if exists ai_audit_logs_select_admin_only on public.ai_audit_logs;
create policy ai_audit_logs_select_admin_only
  on public.ai_audit_logs for select
  to authenticated
  using ((select app_internal.is_admin()));
