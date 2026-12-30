# NIDRAQUELL — Supabase Migrations, RLS & Backup Guide

## 1. Repository Layout

```text
nidraquell/supabase/
├── migrations/
│   ├── 20261226000001_initial_schema.sql   # Schema, 23 tables, FKs, indexes, triggers
│   └── 20261226000002_rls_policies.sql     # Least-privilege grants & RLS policies
└── seed.sql                                # Idempotent [SAMPLE] seed data ONLY
```

## 2. Security Principles Enforced

- **No `service_role` key in Flutter:** The app uses only `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` via `--dart-define-from-file=.env.json` (git-ignored).
- **RLS enabled on all 23 `public` tables.**
- **Private user data** (`profiles`, `user_preferences`, `sleep_diaries`, `therapy_progress`, `routine_progress`, `diet_progress`, `ai_conversations`, `notifications`, `user_feedback`, `subscriptions`, `payment_events`) is strictly scoped to `(select auth.uid()) = user_id` (or `id` on `profiles`) or admin.
- **Public educational content** (`traditions`, `techniques`, `technique_translations`, `evidence_sources`, `therapy_days`, `lessons`, `hypnosis_videos`, `audio_tracks`, `diet_plans`, `meal_options`, `daily_routines`) is readable only when `is_published = true`. Writes are admin-only.
- **Tamper-proof billing & push tables:** Users can `SELECT` their own `subscriptions` and `payment_events`, and read/update/delete their own `notifications`, but cannot insert/forge billing rows or push notifications.
- **Server-enforced admin role:** Admin checks read **only** `auth.jwt() -> 'app_metadata' ->> 'role' = 'admin'` via `app_internal.is_admin()`. Never use `user_metadata` (which users can edit).
- **`content_reviews`** is strictly admin-only.

## 3. Applying Migrations (Supabase CLI)

```sh
cd nidraquell

# Link once to your Supabase project
supabase link --project-ref yrhkmiwprgveztxosfss

# Check remote vs local migration status
supabase migration list

# Push pending migrations safely
supabase db push

# Create a future migration (always use the CLI generator)
supabase migration new <descriptive_name>
```

> **Note:** `seed.sql` contains `[SAMPLE]` placeholder rows only. Review and replace all `is_sample = true` rows with verified production content before public launch.

## 4. Backup & Restore Procedures

### Automated Cloud Backups (Recommended)
- Enable daily backups / Point-in-Time Recovery (PITR) in **Supabase Dashboard → Database → Backups**.

### Manual Logical Backups (`pg_dump` / Supabase CLI)

```sh
# Dump schema only (safe to store alongside repo review)
supabase db dump --schema public,app_internal -f backups/schema_$(date +%Y%m%d).sql

# Dump data only (ENCRYPT and store offline — contains private user data)
supabase db dump --data-only --use-copy -f backups/data_$(date +%Y%m%d).sql

# Dump roles (if custom roles are added later)
supabase db dump --role-only -f backups/roles_$(date +%Y%m%d).sql
```

### Restore Procedure (Staging First)
1. Provision or select a **staging** database branch/project.
2. Restore schema first: `psql "$STAGING_DB_URL" -f backups/schema_YYYYMMDD.sql`
3. Restore data: `psql "$STAGING_DB_URL" -f backups/data_YYYYMMDD.sql`
4. Verify RLS is enabled on all 23 tables and run the isolation test suite.
5. Only restore to production during a maintenance window after staging passes.

## 5. Granting Admin Role (Server-Side Only)

Use the Supabase Dashboard or a secure server script with the `service_role` key (never in Flutter):

```sql
update auth.users
set raw_app_meta_data = coalesce(raw_app_meta_data, '{}'::jsonb) || '{"role":"admin"}'::jsonb
where id = '<target-user-uuid>';
```

The user must refresh their session/JWT before the new `app_metadata.role` claim takes effect.

## 6. Cleanup of Sample Seed Data Before Production

```sql
delete from public.meal_options where is_sample = true;
delete from public.daily_routines where is_sample = true;
delete from public.diet_plans where is_sample = true;
delete from public.audio_tracks where is_sample = true;
delete from public.hypnosis_videos where is_sample = true;
delete from public.lessons where is_sample = true;
delete from public.therapy_days where is_sample = true;
delete from public.evidence_sources where is_sample = true;
delete from public.technique_translations where is_sample = true;
delete from public.techniques where is_sample = true;
delete from public.traditions where is_sample = true;
```
