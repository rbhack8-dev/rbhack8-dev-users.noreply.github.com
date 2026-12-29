-- Phase 14: Admin Content Management (RBAC) & Notification System
-- Adds server-enforced role-based admin authorization, audit logging,
-- aggregate analytics RPC, safe publish/unpublish RPC, and user-configurable
-- timezone-aware notification preferences with quiet hours & daily caps.

-- 1. Role-based Admin Membership Table
create table if not exists public.admin_role_members (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null unique references auth.users(id) on delete cascade,
  role text not null check (
    role in (
      'owner',
      'administrator',
      'content_editor',
      'cultural_reviewer',
      'nutrition_reviewer',
      'support_staff'
    )
  ),
  is_active boolean not null default true,
  assigned_by uuid references auth.users(id) on delete set null,
  notes text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_admin_role_members_role_active
  on public.admin_role_members (role, is_active);

drop trigger if exists trg_admin_role_members_updated_at on public.admin_role_members;
create trigger trg_admin_role_members_updated_at
  before update on public.admin_role_members
  for each row execute function app_internal.set_updated_at();

alter table public.admin_role_members enable row level security;

-- 2. Admin Audit Log Table (append-only trail of staff actions)
create table if not exists public.admin_audit_events (
  id uuid primary key default gen_random_uuid(),
  actor_id uuid references auth.users(id) on delete set null,
  actor_role text not null,
  action text not null,
  entity_type text not null,
  entity_id uuid,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index if not exists idx_admin_audit_events_created_at
  on public.admin_audit_events (created_at desc);

create index if not exists idx_admin_audit_events_entity
  on public.admin_audit_events (entity_type, entity_id);

alter table public.admin_audit_events enable row level security;

-- 3. Server-side RBAC helper functions in non-exposed app_internal schema
create or replace function app_internal.has_admin_role(allowed_roles text[])
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.admin_role_members m
    where m.user_id = (select auth.uid())
      and m.is_active = true
      and m.role = any(allowed_roles)
  )
  or (
    coalesce(((select auth.jwt()) -> 'app_metadata' ->> 'role') = 'admin', false)
    and ('owner' = any(allowed_roles) or 'administrator' = any(allowed_roles))
  );
$$;

create or replace function app_internal.is_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select app_internal.has_admin_role(array['owner', 'administrator']);
$$;

create or replace function app_internal.is_staff()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select app_internal.has_admin_role(array[
    'owner',
    'administrator',
    'content_editor',
    'cultural_reviewer',
    'nutrition_reviewer',
    'support_staff'
  ]);
$$;

create or replace function app_internal.can_edit_content()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select app_internal.has_admin_role(array[
    'owner',
    'administrator',
    'content_editor'
  ]);
$$;

create or replace function app_internal.can_publish_content()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select app_internal.has_admin_role(array['owner', 'administrator']);
$$;

create or replace function app_internal.can_review_content()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select app_internal.has_admin_role(array[
    'owner',
    'administrator',
    'content_editor',
    'cultural_reviewer',
    'nutrition_reviewer'
  ]);
$$;

create or replace function app_internal.can_manage_support()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select app_internal.has_admin_role(array[
    'owner',
    'administrator',
    'support_staff'
  ]);
$$;

revoke all on function app_internal.has_admin_role(text[]) from public, anon;
revoke all on function app_internal.is_admin() from public, anon;
revoke all on function app_internal.is_staff() from public, anon;
revoke all on function app_internal.can_edit_content() from public, anon;
revoke all on function app_internal.can_publish_content() from public, anon;
revoke all on function app_internal.can_review_content() from public, anon;
revoke all on function app_internal.can_manage_support() from public, anon;

grant execute on function app_internal.has_admin_role(text[]) to authenticated;
grant execute on function app_internal.is_admin() to authenticated;
grant execute on function app_internal.is_staff() to authenticated;
grant execute on function app_internal.can_edit_content() to authenticated;
grant execute on function app_internal.can_publish_content() to authenticated;
grant execute on function app_internal.can_review_content() to authenticated;
grant execute on function app_internal.can_manage_support() to authenticated;

-- 4. RLS Policies for admin_role_members
drop policy if exists admin_role_members_select_self_or_admin on public.admin_role_members;
create policy admin_role_members_select_self_or_admin
  on public.admin_role_members for select
  to authenticated
  using (
    (select auth.uid()) = user_id
    or (select app_internal.is_admin())
  );

drop policy if exists admin_role_members_insert_admin on public.admin_role_members;
create policy admin_role_members_insert_admin
  on public.admin_role_members for insert
  to authenticated
  with check ((select app_internal.is_admin()));

drop policy if exists admin_role_members_update_admin on public.admin_role_members;
create policy admin_role_members_update_admin
  on public.admin_role_members for update
  to authenticated
  using ((select app_internal.is_admin()))
  with check ((select app_internal.is_admin()));

drop policy if exists admin_role_members_delete_admin on public.admin_role_members;
create policy admin_role_members_delete_admin
  on public.admin_role_members for delete
  to authenticated
  using ((select app_internal.has_admin_role(array['owner'])));

-- 5. RLS Policies for admin_audit_events
drop policy if exists admin_audit_events_select_admin on public.admin_audit_events;
create policy admin_audit_events_select_admin
  on public.admin_audit_events for select
  to authenticated
  using ((select app_internal.is_admin()));

drop policy if exists admin_audit_events_insert_staff on public.admin_audit_events;
create policy admin_audit_events_insert_staff
  on public.admin_audit_events for insert
  to authenticated
  with check (
    (select app_internal.is_staff())
    and (actor_id is null or actor_id = (select auth.uid()))
  );

-- 6. Extend content_reviews with review_domain and role-based RLS
alter table public.content_reviews
  add column if not exists review_domain text not null default 'safety';

alter table public.content_reviews
  drop constraint if exists content_reviews_review_domain_check;
alter table public.content_reviews
  add constraint content_reviews_review_domain_check
  check (review_domain in ('safety', 'cultural', 'nutrition', 'editorial'));

drop policy if exists content_reviews_select_admin on public.content_reviews;
create policy content_reviews_select_admin
  on public.content_reviews for select
  to authenticated
  using ((select app_internal.can_review_content()));

drop policy if exists content_reviews_insert_admin on public.content_reviews;
create policy content_reviews_insert_admin
  on public.content_reviews for insert
  to authenticated
  with check ((select app_internal.can_review_content()));

drop policy if exists content_reviews_update_admin on public.content_reviews;
create policy content_reviews_update_admin
  on public.content_reviews for update
  to authenticated
  using ((select app_internal.can_review_content()))
  with check ((select app_internal.can_review_content()));

-- 7. Extend user_feedback RLS so support_staff can triage feedback
drop policy if exists user_feedback_select_own_or_admin on public.user_feedback;
create policy user_feedback_select_own_or_admin
  on public.user_feedback for select
  to authenticated
  using (
    (select auth.uid()) = user_id
    or (select app_internal.can_manage_support())
  );

drop policy if exists user_feedback_update_admin on public.user_feedback;
create policy user_feedback_update_admin
  on public.user_feedback for update
  to authenticated
  using ((select app_internal.can_manage_support()))
  with check ((select app_internal.can_manage_support()));

-- 8. Extend user_preferences with timezone-aware notification settings
alter table public.user_preferences
  add column if not exists notification_timezone text not null default 'UTC',
  add column if not exists quiet_hours_enabled boolean not null default true,
  add column if not exists quiet_hours_start_minutes integer not null default 1350,
  add column if not exists quiet_hours_end_minutes integer not null default 420,
  add column if not exists daily_course_reminder_enabled boolean not null default true,
  add column if not exists daily_course_reminder_minutes integer not null default 540,
  add column if not exists bedtime_reminder_enabled boolean not null default true,
  add column if not exists routine_reminder_enabled boolean not null default true,
  add column if not exists new_content_notifications_enabled boolean not null default true,
  add column if not exists subscription_notifications_enabled boolean not null default true,
  add column if not exists milestone_notifications_enabled boolean not null default true,
  add column if not exists max_daily_notifications integer not null default 4,
  add column if not exists notification_permission_status text not null default 'unknown';

alter table public.user_preferences
  drop constraint if exists user_preferences_quiet_start_check;
alter table public.user_preferences
  add constraint user_preferences_quiet_start_check
  check (quiet_hours_start_minutes >= 0 and quiet_hours_start_minutes <= 1439);

alter table public.user_preferences
  drop constraint if exists user_preferences_quiet_end_check;
alter table public.user_preferences
  add constraint user_preferences_quiet_end_check
  check (quiet_hours_end_minutes >= 0 and quiet_hours_end_minutes <= 1439);

alter table public.user_preferences
  drop constraint if exists user_preferences_course_reminder_check;
alter table public.user_preferences
  add constraint user_preferences_course_reminder_check
  check (daily_course_reminder_minutes >= 0 and daily_course_reminder_minutes <= 1439);

alter table public.user_preferences
  drop constraint if exists user_preferences_max_daily_notif_check;
alter table public.user_preferences
  add constraint user_preferences_max_daily_notif_check
  check (max_daily_notifications >= 1 and max_daily_notifications <= 10);

alter table public.user_preferences
  drop constraint if exists user_preferences_notif_perm_status_check;
alter table public.user_preferences
  add constraint user_preferences_notif_perm_status_check
  check (notification_permission_status in ('unknown', 'granted', 'denied', 'provisional'));

-- 9. Constrain notification categories
alter table public.notifications
  drop constraint if exists notifications_category_check;
alter table public.notifications
  add constraint notifications_category_check
  check (
    category in (
      'daily_course',
      'bedtime',
      'routine',
      'new_content',
      'subscription',
      'milestone',
      'reminder',
      'system'
    )
  );

-- 10. Aggregate Analytics RPC (zero PII, server-enforced staff check)
create or replace function public.get_admin_analytics()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not app_internal.is_staff() then
    raise exception 'Insufficient privileges to access admin analytics'
      using errcode = '42501';
  end if;

  return jsonb_build_object(
    'total_users', (select count(*) from public.profiles),
    'active_subscriptions_standard', (
      select count(*) from public.subscriptions
      where plan_code = 'standard' and status in ('active', 'trialing', 'grace_period')
    ),
    'active_subscriptions_premium', (
      select count(*) from public.subscriptions
      where plan_code = 'premium' and status in ('active', 'trialing', 'grace_period')
    ),
    'published_traditions', (select count(*) from public.traditions where is_published = true),
    'total_traditions', (select count(*) from public.traditions),
    'published_techniques', (select count(*) from public.techniques where is_published = true),
    'total_techniques', (select count(*) from public.techniques),
    'published_therapy_days', (select count(*) from public.therapy_days where is_published = true),
    'total_therapy_days', (select count(*) from public.therapy_days),
    'published_lessons', (select count(*) from public.lessons where is_published = true),
    'total_lessons', (select count(*) from public.lessons),
    'published_videos', (select count(*) from public.hypnosis_videos where is_published = true),
    'total_videos', (select count(*) from public.hypnosis_videos),
    'published_audio', (select count(*) from public.audio_tracks where is_published = true),
    'total_audio', (select count(*) from public.audio_tracks),
    'published_meals', (select count(*) from public.meal_options where is_published = true),
    'total_meals', (select count(*) from public.meal_options),
    'pending_reviews', (select count(*) from public.content_reviews where status in ('draft', 'in_review')),
    'open_feedback', (select count(*) from public.user_feedback where status in ('new', 'reviewed')),
    'unread_notifications', (select count(*) from public.notifications where is_read = false)
  );
end;
$$;

revoke all on function public.get_admin_analytics() from public, anon;
grant execute on function public.get_admin_analytics() to authenticated;

-- 11. Server-enforced Publish/Unpublish RPC (Owner & Administrator only)
create or replace function public.admin_set_content_published(
  p_entity_type text,
  p_entity_id uuid,
  p_is_published boolean
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_table text;
  v_actor_role text;
  v_rows integer;
begin
  if not app_internal.can_publish_content() then
    raise exception 'Only owners and administrators can publish or unpublish content'
      using errcode = '42501';
  end if;

  v_table := case p_entity_type
    when 'tradition' then 'traditions'
    when 'technique' then 'techniques'
    when 'therapy_day' then 'therapy_days'
    when 'lesson' then 'lessons'
    when 'hypnosis_video' then 'hypnosis_videos'
    when 'audio_track' then 'audio_tracks'
    when 'diet_plan' then 'diet_plans'
    when 'meal_option' then 'meal_options'
    when 'daily_routine' then 'daily_routines'
    else null
  end;

  if v_table is null then
    raise exception 'Unsupported content entity type: %', p_entity_type
      using errcode = '22023';
  end if;

  execute format(
    'update public.%I set is_published = $1, updated_at = now() where id = $2',
    v_table
  )
  using p_is_published, p_entity_id;

  get diagnostics v_rows = row_count;

  select coalesce(
    (select role from public.admin_role_members where user_id = (select auth.uid()) and is_active = true),
    'administrator'
  ) into v_actor_role;

  insert into public.admin_audit_events (
    actor_id,
    actor_role,
    action,
    entity_type,
    entity_id,
    metadata
  ) values (
    (select auth.uid()),
    v_actor_role,
    case when p_is_published then 'publish' else 'unpublish' end,
    p_entity_type,
    p_entity_id,
    jsonb_build_object('is_published', p_is_published, 'rows_updated', v_rows)
  );

  return v_rows > 0;
end;
$$;

revoke all on function public.admin_set_content_published(text, uuid, boolean) from public, anon;
grant execute on function public.admin_set_content_published(text, uuid, boolean) to authenticated;

-- 12. Grants for Data API exposure
grant select, insert, update, delete on public.admin_role_members to authenticated;
grant select, insert on public.admin_audit_events to authenticated;
