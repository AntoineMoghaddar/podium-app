-- Pod1um.ai — ACC Live Telemetry Schema
-- Run this in Supabase SQL Editor

-- ═══════════════════════════════════════════
-- 1. ALTER SESSIONS TABLE (add ACC-specific columns)
-- ═══════════════════════════════════════════
alter table public.sessions
  add column if not exists session_type text not null default 'Race',
  add column if not exists best_lap_ms  int,
  add column if not exists is_live      boolean not null default false,
  add column if not exists ended_at     timestamptz;

-- ═══════════════════════════════════════════
-- 2. LAPS (per-lap data)
-- ═══════════════════════════════════════════
create table if not exists public.laps (
  id                uuid primary key default gen_random_uuid(),
  session_id        text not null references public.sessions(id) on delete cascade,
  lap_number        int not null,
  lap_time_ms       int,
  sector1_ms        int,
  sector2_ms        int,
  sector3_ms        int,
  is_valid          boolean not null default true,
  is_personal_best  boolean not null default false,
  position          int,
  gap_ahead         double precision,
  gap_behind        double precision,
  created_at        timestamptz not null default now(),

  unique (session_id, lap_number)
);

create index if not exists idx_laps_session on public.laps(session_id);

-- ═══════════════════════════════════════════
-- 3. TELEMETRY SAMPLES (time-series within a lap)
-- ═══════════════════════════════════════════
create table if not exists public.telemetry_samples (
  id              uuid primary key default gen_random_uuid(),
  lap_id          uuid not null references public.laps(id) on delete cascade,
  track_position  double precision not null,
  speed_kmh       double precision,
  throttle_pct    double precision,
  brake_pct       double precision,
  gear            smallint,
  recorded_at     timestamptz not null default now()
);

create index if not exists idx_telemetry_samples_lap
  on public.telemetry_samples(lap_id, track_position);

-- ═══════════════════════════════════════════
-- 4. COACHING MESSAGES (live + post-session)
-- ═══════════════════════════════════════════
create table if not exists public.coaching_messages (
  id          uuid primary key default gen_random_uuid(),
  session_id  text not null references public.sessions(id) on delete cascade,
  lap_number  int,
  message     text not null,
  category    text not null default 'general',
  severity    text not null default 'info',
  is_live     boolean not null default true,
  created_at  timestamptz not null default now()
);

create index if not exists idx_coaching_session
  on public.coaching_messages(session_id);
