-- Pod1um.ai MVP v2 Schema
-- Run this in Supabase SQL Editor

-- ═══════════════════════════════════════════
-- 1. SYSTEMS (device/login tracking)
-- ═══════════════════════════════════════════
create table if not exists public.systems (
  id              uuid primary key default gen_random_uuid(),
  system_number   text unique not null,
  driver_name     text not null default '',
  team_name       text not null default '',
  country         text not null default '',
  preferred_car   text not null default 'Ferrari 296 GT3',
  preferred_track text not null default 'Monza',
  driver_level    text not null default 'Intermediate',
  created_at      timestamptz not null default now()
);

-- ═══════════════════════════════════════════
-- 2. TEAMS
-- ═══════════════════════════════════════════
create table if not exists public.teams (
  id          uuid primary key default gen_random_uuid(),
  system_id   uuid references public.systems(id) on delete cascade,
  name        text not null default '',
  created_at  timestamptz not null default now()
);

-- ═══════════════════════════════════════════
-- 3. CREW SLOTS
-- ═══════════════════════════════════════════
create table if not exists public.crew_slots (
  id            uuid primary key default gen_random_uuid(),
  team_id       uuid references public.teams(id) on delete cascade,
  role          text not null,
  candidate_id  uuid references public.crew_candidates(id),
  hired_at      timestamptz
);

-- ═══════════════════════════════════════════
-- 4. CREW CANDIDATES
-- ═══════════════════════════════════════════
create table if not exists public.crew_candidates (
  id                uuid primary key default gen_random_uuid(),
  name              text not null,
  role              text not null,
  country           text not null default '',
  personality_type  text not null default '',
  background        text not null default '',
  voice             text not null default '',
  training          text not null default '',
  sim_titles        text[] default '{}',
  series_focus      text not null default '',
  sessions_supported int not null default 0,
  strengths         text[] default '{}',
  badge             text not null default ''
);

-- ═══════════════════════════════════════════
-- 5. MAILS
-- ═══════════════════════════════════════════
create table if not exists public.mails (
  id            uuid primary key default gen_random_uuid(),
  system_id     uuid references public.systems(id) on delete cascade,
  from_name     text not null,
  subject       text not null,
  body          text not null,
  date          timestamptz not null default now(),
  is_read       boolean not null default false,
  applicant_id  uuid references public.crew_candidates(id)
);

-- ═══════════════════════════════════════════
-- 6. ACHIEVEMENTS
-- ═══════════════════════════════════════════
create table if not exists public.achievements (
  id          text primary key,
  title       text not null,
  description text not null default '',
  category    text not null
);

create table if not exists public.user_achievements (
  system_id      uuid references public.systems(id) on delete cascade,
  achievement_id text references public.achievements(id),
  unlocked_at    timestamptz not null default now(),
  primary key (system_id, achievement_id)
);

-- ═══════════════════════════════════════════
-- 7. SESSIONS (race results)
-- ═══════════════════════════════════════════
create table if not exists public.sessions (
  id                  uuid primary key default gen_random_uuid(),
  system_id           uuid references public.systems(id) on delete cascade,
  track_name          text not null,
  car                 text not null,
  date                timestamptz not null default now(),
  qualifying_position int,
  finish_position     int,
  total_laps          int not null default 0,
  clean_laps          int not null default 0,
  best_lap_time       double precision,
  is_demo             boolean not null default true
);

-- ═══════════════════════════════════════════
-- 8. TELEMETRY SUMMARIES
-- ═══════════════════════════════════════════
create table if not exists public.telemetry_summaries (
  id          uuid primary key default gen_random_uuid(),
  session_id  uuid references public.sessions(id) on delete cascade,
  lap_count   int not null default 0,
  best_lap    double precision,
  avg_speed   double precision,
  avg_braking double precision,
  created_at  timestamptz not null default now()
);

-- ═══════════════════════════════════════════
-- 9. APP SETTINGS
-- ═══════════════════════════════════════════
create table if not exists public.app_settings (
  system_id          uuid primary key references public.systems(id) on delete cascade,
  ai_beep_before     boolean not null default true,
  ai_beep_after      boolean not null default false,
  demo_mode          boolean not null default true,
  subscription_plan  text not null default 'Pro'
);

-- ═══════════════════════════════════════════
-- 10. SUBSCRIPTIONS
-- ═══════════════════════════════════════════
create table if not exists public.subscriptions (
  id           uuid primary key default gen_random_uuid(),
  system_id    uuid references public.systems(id) on delete cascade,
  plan         text not null default 'Pro',
  member_since timestamptz not null default now(),
  renewal_date timestamptz,
  is_active    boolean not null default true
);
