-- SOMNIVA Phase 4: Row Level Security (RLS) Policies & Least-Privilege Grants
--
-- Security Model:
--   * RLS enabled on ALL 23 tables in `public`
--   * Explicit `TO anon` / `TO authenticated` clauses (never deprecated `auth.role()`)
--   * Ownership predicates wrap `auth.uid()` in `(select auth.uid())` for planner caching
--   * All UPDATE policies include both `USING` and `WITH CHECK`
--   * Admin access strictly enforced server-side via `app_internal.is_admin()`
--     reading JWT `app_metadata.role = 'admin'` (never user-editable `user_metadata`)
--   * Public educational content is readable ONLY when `is_published = true`
--   * `content_reviews` is strictly admin-only
--   * `subscriptions` & `payment_events` are read-only for owners; writes are admin/service_role only

-- Enable RLS on all 23 tables
alter table public.profiles enable row level security;
alter table public.user_preferences enable row level security;
alter table public.traditions enable row level security;
alter table public.techniques enable row level security;
alter table public.technique_translations enable row level security;
alter table public.evidence_sources enable row level security;
alter table public.therapy_days enable row level security;
alter table public.lessons enable row level security;
alter table public.hypnosis_videos enable row level security;
alter table public.audio_tracks enable row level security;
alter table public.diet_plans enable row level security;
alter table public.meal_options enable row level security;
alter table public.daily_routines enable row level security;
alter table public.sleep_diaries enable row level security;
alter table public.therapy_progress enable row level security;
alter table public.routine_progress enable row level security;
alter table public.diet_progress enable row level security;
alter table public.subscriptions enable row level security;
alter table public.payment_events enable row level security;
alter table public.ai_conversations enable row level security;
alter table public.notifications enable row level security;
alter table public.user_feedback enable row level security;
alter table public.content_reviews enable row level security;

-- Reset default grants explicitly for least privilege
revoke all on all tables in schema public from anon, authenticated;

-- Public published educational content: SELECT for anon & authenticated, full access for authenticated admins
grant select on table
  public.traditions,
  public.techniques,
  public.technique_translations,
  public.evidence_sources,
  public.therapy_days,
  public.lessons,
  public.hypnosis_videos,
  public.audio_tracks,
  public.diet_plans,
  public.meal_options,
  public.daily_routines
to anon, authenticated;

grant insert, update, delete on table
  public.traditions,
  public.techniques,
  public.technique_translations,
  public.evidence_sources,
  public.therapy_days,
  public.lessons,
  public.hypnosis_videos,
  public.audio_tracks,
  public.diet_plans,
  public.meal_options,
  public.daily_routines
to authenticated;

-- Private user tables: authenticated only (scoped strictly by RLS)
grant select, insert, update, delete on table
  public.profiles,
  public.user_preferences,
  public.sleep_diaries,
  public.therapy_progress,
  public.routine_progress,
  public.diet_progress,
  public.ai_conversations,
  public.notifications,
  public.user_feedback,
  public.subscriptions,
  public.payment_events,
  public.content_reviews
to authenticated;

-- ============================================================================
-- 1. PROFILES & USER PREFERENCES
-- ============================================================================

create policy "profiles_select_own_or_admin" on public.profiles
  for select to authenticated
  using ((select auth.uid()) = id or (select app_internal.is_admin()));

create policy "profiles_insert_own_or_admin" on public.profiles
  for insert to authenticated
  with check ((select auth.uid()) = id or (select app_internal.is_admin()));

create policy "profiles_update_own_or_admin" on public.profiles
  for update to authenticated
  using ((select auth.uid()) = id or (select app_internal.is_admin()))
  with check ((select auth.uid()) = id or (select app_internal.is_admin()));

create policy "profiles_delete_own_or_admin" on public.profiles
  for delete to authenticated
  using ((select auth.uid()) = id or (select app_internal.is_admin()));

create policy "user_preferences_select_own_or_admin" on public.user_preferences
  for select to authenticated
  using ((select auth.uid()) = user_id or (select app_internal.is_admin()));

create policy "user_preferences_insert_own_or_admin" on public.user_preferences
  for insert to authenticated
  with check ((select auth.uid()) = user_id or (select app_internal.is_admin()));

create policy "user_preferences_update_own_or_admin" on public.user_preferences
  for update to authenticated
  using ((select auth.uid()) = user_id or (select app_internal.is_admin()))
  with check ((select auth.uid()) = user_id or (select app_internal.is_admin()));

create policy "user_preferences_delete_own_or_admin" on public.user_preferences
  for delete to authenticated
  using ((select auth.uid()) = user_id or (select app_internal.is_admin()));

-- ============================================================================
-- 2. PUBLIC PUBLISHED EDUCATIONAL CONTENT (11 TABLES)
-- ============================================================================

do $$
declare
  tbl text;
begin
  foreach tbl in array array[
    'traditions',
    'techniques',
    'technique_translations',
    'evidence_sources',
    'therapy_days',
    'lessons',
    'hypnosis_videos',
    'audio_tracks',
    'diet_plans',
    'meal_options',
    'daily_routines'
  ]
  loop
    execute format(
      'create policy %I on public.%I for select to anon using (is_published = true);',
      tbl || '_select_published_anon',
      tbl
    );
    execute format(
      'create policy %I on public.%I for select to authenticated using (is_published = true or (select app_internal.is_admin()));',
      tbl || '_select_published_or_admin',
      tbl
    );
    execute format(
      'create policy %I on public.%I for insert to authenticated with check ((select app_internal.is_admin()));',
      tbl || '_insert_admin',
      tbl
    );
    execute format(
      'create policy %I on public.%I for update to authenticated using ((select app_internal.is_admin())) with check ((select app_internal.is_admin()));',
      tbl || '_update_admin',
      tbl
    );
    execute format(
      'create policy %I on public.%I for delete to authenticated using ((select app_internal.is_admin()));',
      tbl || '_delete_admin',
      tbl
    );
  end loop;
end;
$$;

-- ============================================================================
-- 3. PRIVATE USER-OWNED LOGGING, PROGRESS & AI TABLES
-- ============================================================================

do $$
declare
  tbl text;
begin
  foreach tbl in array array[
    'sleep_diaries',
    'therapy_progress',
    'routine_progress',
    'diet_progress',
    'ai_conversations'
  ]
  loop
    execute format(
      'create policy %I on public.%I for select to authenticated using ((select auth.uid()) = user_id or (select app_internal.is_admin()));',
      tbl || '_select_own_or_admin',
      tbl
    );
    execute format(
      'create policy %I on public.%I for insert to authenticated with check ((select auth.uid()) = user_id or (select app_internal.is_admin()));',
      tbl || '_insert_own_or_admin',
      tbl
    );
    execute format(
      'create policy %I on public.%I for update to authenticated using ((select auth.uid()) = user_id or (select app_internal.is_admin())) with check ((select auth.uid()) = user_id or (select app_internal.is_admin()));',
      tbl || '_update_own_or_admin',
      tbl
    );
    execute format(
      'create policy %I on public.%I for delete to authenticated using ((select auth.uid()) = user_id or (select app_internal.is_admin()));',
      tbl || '_delete_own_or_admin',
      tbl
    );
  end loop;
end;
$$;

-- ============================================================================
-- 4. SUBSCRIPTIONS & PAYMENT EVENTS (Owner Read-Only; Server/Admin Write-Only)
-- ============================================================================

create policy "subscriptions_select_own_or_admin" on public.subscriptions
  for select to authenticated
  using ((select auth.uid()) = user_id or (select app_internal.is_admin()));

create policy "subscriptions_insert_admin" on public.subscriptions
  for insert to authenticated
  with check ((select app_internal.is_admin()));

create policy "subscriptions_update_admin" on public.subscriptions
  for update to authenticated
  using ((select app_internal.is_admin()))
  with check ((select app_internal.is_admin()));

create policy "subscriptions_delete_admin" on public.subscriptions
  for delete to authenticated
  using ((select app_internal.is_admin()));

create policy "payment_events_select_own_or_admin" on public.payment_events
  for select to authenticated
  using ((select auth.uid()) = user_id or (select app_internal.is_admin()));

create policy "payment_events_insert_admin" on public.payment_events
  for insert to authenticated
  with check ((select app_internal.is_admin()));

create policy "payment_events_update_admin" on public.payment_events
  for update to authenticated
  using ((select app_internal.is_admin()))
  with check ((select app_internal.is_admin()));

create policy "payment_events_delete_admin" on public.payment_events
  for delete to authenticated
  using ((select app_internal.is_admin()));

-- ============================================================================
-- 5. NOTIFICATIONS (Owner Read/Update/Delete; Admin/Server Insert)
-- ============================================================================

create policy "notifications_select_own_or_admin" on public.notifications
  for select to authenticated
  using ((select auth.uid()) = user_id or (select app_internal.is_admin()));

create policy "notifications_insert_admin" on public.notifications
  for insert to authenticated
  with check ((select app_internal.is_admin()));

create policy "notifications_update_own_or_admin" on public.notifications
  for update to authenticated
  using ((select auth.uid()) = user_id or (select app_internal.is_admin()))
  with check ((select auth.uid()) = user_id or (select app_internal.is_admin()));

create policy "notifications_delete_own_or_admin" on public.notifications
  for delete to authenticated
  using ((select auth.uid()) = user_id or (select app_internal.is_admin()));

-- ============================================================================
-- 6. USER FEEDBACK (Owner Create/Read; Admin Review/Update/Delete)
-- ============================================================================

create policy "user_feedback_select_own_or_admin" on public.user_feedback
  for select to authenticated
  using ((select auth.uid()) = user_id or (select app_internal.is_admin()));

create policy "user_feedback_insert_own_or_admin" on public.user_feedback
  for insert to authenticated
  with check ((select auth.uid()) = user_id or (select app_internal.is_admin()));

create policy "user_feedback_update_admin" on public.user_feedback
  for update to authenticated
  using ((select app_internal.is_admin()))
  with check ((select app_internal.is_admin()));

create policy "user_feedback_delete_own_or_admin" on public.user_feedback
  for delete to authenticated
  using ((select auth.uid()) = user_id or (select app_internal.is_admin()));

-- ============================================================================
-- 7. CONTENT REVIEWS (Strictly Admin-Only)
-- ============================================================================

create policy "content_reviews_select_admin" on public.content_reviews
  for select to authenticated
  using ((select app_internal.is_admin()));

create policy "content_reviews_insert_admin" on public.content_reviews
  for insert to authenticated
  with check ((select app_internal.is_admin()));

create policy "content_reviews_update_admin" on public.content_reviews
  for update to authenticated
  using ((select app_internal.is_admin()))
  with check ((select app_internal.is_admin()));

create policy "content_reviews_delete_admin" on public.content_reviews
  for delete to authenticated
  using ((select app_internal.is_admin()));
