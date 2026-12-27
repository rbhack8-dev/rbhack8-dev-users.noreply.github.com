-- SOMNIVA Phase 8: Premium Sleep Sound Library & Audio Player
--
-- Extends `public.audio_tracks` with license/attribution, category taxonomy,
-- full-length duration metadata, and secure storage path fields.
-- Adds per-user `audio_playlists`, `audio_playlist_items`, and
-- `audio_recently_played` tables with strict RLS.

alter table public.audio_tracks
  add column if not exists description text not null default '',
  add column if not exists description_hi text not null default '',
  add column if not exists license_name text not null default '',
  add column if not exists license_url text,
  add column if not exists attribution_text text not null default '',
  add column if not exists storage_bucket text,
  add column if not exists storage_path text,
  add column if not exists is_full_length boolean not null default false,
  add column if not exists is_offline_allowed boolean not null default false;

-- Enforce valid category taxonomy (supports all 11 Phase 8 categories + legacy 'soundscape')
alter table public.audio_tracks
  drop constraint if exists audio_tracks_category_check;

alter table public.audio_tracks
  add constraint audio_tracks_category_check check (
    category in (
      'soundscape',
      'rain',
      'ocean',
      'forest',
      'wind',
      'night_ambience',
      'white_noise',
      'pink_noise',
      'brown_noise',
      'instrumental_ambience',
      'singing_bowl',
      'nature_sounds'
    )
  );

-- Production full-length published tracks must be at least 60 minutes (3600s).
-- Sample metadata rows (`is_sample = true`) are exempt until real audio is uploaded.
alter table public.audio_tracks
  drop constraint if exists audio_tracks_full_length_duration_check;

alter table public.audio_tracks
  add constraint audio_tracks_full_length_duration_check check (
    is_sample = true
    or is_full_length = false
    or (duration_seconds is not null and duration_seconds >= 3600)
  );

create index if not exists idx_audio_tracks_category_published
  on public.audio_tracks (is_published, category, duration_seconds);

-- User Playlists
create table if not exists public.audio_playlists (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  name text not null,
  description text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_audio_playlists_user_id
  on public.audio_playlists (user_id, created_at desc);

-- Playlist Items
create table if not exists public.audio_playlist_items (
  id uuid primary key default gen_random_uuid(),
  playlist_id uuid not null references public.audio_playlists(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  audio_track_id uuid not null references public.audio_tracks(id) on delete cascade,
  sort_order integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (playlist_id, audio_track_id)
);

create index if not exists idx_audio_playlist_items_playlist_id
  on public.audio_playlist_items (playlist_id, sort_order);
create index if not exists idx_audio_playlist_items_user_id
  on public.audio_playlist_items (user_id);
create index if not exists idx_audio_playlist_items_track_id
  on public.audio_playlist_items (audio_track_id);

-- Recently Played
create table if not exists public.audio_recently_played (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  audio_track_id uuid not null references public.audio_tracks(id) on delete cascade,
  last_position_seconds integer not null default 0 check (last_position_seconds >= 0),
  played_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, audio_track_id)
);

create index if not exists idx_audio_recently_played_user_played
  on public.audio_recently_played (user_id, played_at desc);
create index if not exists idx_audio_recently_played_track_id
  on public.audio_recently_played (audio_track_id);

-- updated_at triggers
do $$
declare
  tbl text;
begin
  foreach tbl in array array[
    'audio_playlists',
    'audio_playlist_items',
    'audio_recently_played'
  ]
  loop
    execute format('drop trigger if exists set_updated_at_%I on public.%I;', tbl, tbl);
    execute format(
      'create trigger set_updated_at_%I before update on public.%I for each row execute function app_internal.set_updated_at();',
      tbl,
      tbl
    );
  end loop;
end;
$$;

-- Strict RLS & least-privilege grants
alter table public.audio_playlists enable row level security;
alter table public.audio_playlist_items enable row level security;
alter table public.audio_recently_played enable row level security;

revoke all on table
  public.audio_playlists,
  public.audio_playlist_items,
  public.audio_recently_played
from anon, authenticated;

grant select, insert, update, delete on table
  public.audio_playlists,
  public.audio_playlist_items,
  public.audio_recently_played
to authenticated;

do $$
declare
  tbl text;
begin
  foreach tbl in array array[
    'audio_playlists',
    'audio_playlist_items',
    'audio_recently_played'
  ]
  loop
    execute format(
      'drop policy if exists %I on public.%I;',
      tbl || '_select_own_or_admin',
      tbl
    );
    execute format(
      'create policy %I on public.%I for select to authenticated using ((select auth.uid()) = user_id or (select app_internal.is_admin()));',
      tbl || '_select_own_or_admin',
      tbl
    );
    execute format(
      'drop policy if exists %I on public.%I;',
      tbl || '_insert_own_or_admin',
      tbl
    );
    execute format(
      'create policy %I on public.%I for insert to authenticated with check ((select auth.uid()) = user_id or (select app_internal.is_admin()));',
      tbl || '_insert_own_or_admin',
      tbl
    );
    execute format(
      'drop policy if exists %I on public.%I;',
      tbl || '_update_own_or_admin',
      tbl
    );
    execute format(
      'create policy %I on public.%I for update to authenticated using ((select auth.uid()) = user_id or (select app_internal.is_admin())) with check ((select auth.uid()) = user_id or (select app_internal.is_admin()));',
      tbl || '_update_own_or_admin',
      tbl
    );
    execute format(
      'drop policy if exists %I on public.%I;',
      tbl || '_delete_own_or_admin',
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

-- Update existing sample audio track metadata (still NO fake audio URL!)
update public.audio_tracks
set category = 'rain',
    description = '[SAMPLE] Metadata-only rain soundscape placeholder. Attach a licensed >=60-minute audio file before publishing for playback.',
    description_hi = '[SAMPLE] केवल मेटाडेटा प्लेसहोल्डर। प्लेबैक से पहले लाइसेंस प्राप्त >=60 मिनट की ऑडियो फ़ाइल जोड़ें।',
    license_name = 'PENDING_LICENSED_AUDIO',
    attribution_text = '[SAMPLE] Replace with verified original/licensed track attribution.',
    is_full_length = false,
    is_offline_allowed = false
where id = '70000000-0000-0000-0000-000000000001' and is_sample = true;
