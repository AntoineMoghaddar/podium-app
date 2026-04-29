-- ═══════════════════════════════════════════════════════════════
-- Pod1um.ai — Complete Database Schema
-- Run this ONCE in Supabase SQL Editor on a fresh project.
-- This replaces migrations 001, 002, 003, and 004.
-- ═══════════════════════════════════════════════════════════════

-- ─── Drop existing tables (in reverse dependency order) ─────────
drop trigger if exists on_auth_user_created on auth.users;
drop function if exists public.handle_new_user();

drop table if exists public.telemetry_samples cascade;
drop table if exists public.coaching_messages cascade;
drop table if exists public.laps cascade;
drop table if exists public.telemetry_summaries cascade;
drop table if exists public.coaching_feedback cascade;
drop table if exists public.session_laps cascade;
drop table if exists public.subscriptions cascade;
drop table if exists public.app_settings cascade;
drop table if exists public.user_achievements cascade;
drop table if exists public.achievements cascade;
drop table if exists public.mails cascade;
drop table if exists public.crew_slots cascade;
drop table if exists public.crew_candidates cascade;
drop table if exists public.teams cascade;
drop table if exists public.sessions cascade;
drop table if exists public.user_settings cascade;
drop table if exists public.systems cascade;
drop table if exists public.profiles cascade;


-- ═══════════════════════════════════════════
-- 1. PROFILES (linked to Supabase auth)
-- ═══════════════════════════════════════════
create table public.profiles (
  id              uuid primary key references auth.users(id) on delete cascade,
  email           text not null default '',
  display_name    text not null default '',
  team_name       text not null default '',
  country         text not null default '',
  preferred_car   text not null default 'Ferrari 296 GT3',
  preferred_track text not null default 'Monza',
  driving_level   text not null default 'Intermediate',
  coaching_style  text not null default 'Balanced',
  avatar_url      text,
  created_at      timestamptz not null default now()
);

alter table public.profiles enable row level security;
create policy "profiles_select" on public.profiles for select using (auth.uid() = id);
create policy "profiles_update" on public.profiles for update using (auth.uid() = id);
create policy "profiles_insert" on public.profiles for insert with check (auth.uid() = id);


-- ═══════════════════════════════════════════
-- 2. USER SETTINGS
-- ═══════════════════════════════════════════
create table public.user_settings (
  user_id             uuid primary key references public.profiles(id) on delete cascade,
  demo_mode           boolean not null default true,
  dark_mode           boolean not null default true,
  coaching_intensity  text not null default 'medium',
  audio_feedback      boolean not null default false,
  units               text not null default 'metric'
);

alter table public.user_settings enable row level security;
create policy "settings_select" on public.user_settings for select using (auth.uid() = user_id);
create policy "settings_insert" on public.user_settings for insert with check (auth.uid() = user_id);
create policy "settings_update" on public.user_settings for update using (auth.uid() = user_id);


-- ═══════════════════════════════════════════
-- 3. SYSTEMS (device/login, linked to auth)
-- ═══════════════════════════════════════════
create table public.systems (
  id              uuid primary key default gen_random_uuid(),
  auth_id         uuid unique references auth.users(id) on delete cascade,
  system_number   text unique not null,
  driver_name     text not null default '',
  team_name       text not null default '',
  country         text not null default '',
  preferred_car   text not null default 'Ferrari 296 GT3',
  preferred_track text not null default 'Monza',
  driver_level    text not null default 'Intermediate',
  created_at      timestamptz not null default now()
);

alter table public.systems enable row level security;
create policy "systems_select" on public.systems for select using (auth.uid() = auth_id);
create policy "systems_update" on public.systems for update using (auth.uid() = auth_id);
create policy "systems_insert" on public.systems for insert with check (auth.uid() = auth_id);


-- ═══════════════════════════════════════════
-- 4. TEAMS
-- ═══════════════════════════════════════════
create table public.teams (
  id          uuid primary key default gen_random_uuid(),
  system_id   uuid references public.systems(id) on delete cascade,
  name        text not null default '',
  created_at  timestamptz not null default now()
);


-- ═══════════════════════════════════════════
-- 5. CREW CANDIDATES
-- ═══════════════════════════════════════════
create table public.crew_candidates (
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
-- 6. CREW SLOTS
-- ═══════════════════════════════════════════
create table public.crew_slots (
  id            uuid primary key default gen_random_uuid(),
  team_id       uuid references public.teams(id) on delete cascade,
  role          text not null,
  candidate_id  uuid references public.crew_candidates(id),
  hired_at      timestamptz
);


-- ═══════════════════════════════════════════
-- 7. MAILS
-- ═══════════════════════════════════════════
create table public.mails (
  id            uuid primary key default gen_random_uuid(),
  system_id     uuid references public.systems(id) on delete cascade,
  from_name     text not null,
  subject       text not null,
  body          text not null,
  date          timestamptz not null default now(),
  is_read       boolean not null default false,
  applicant_id  uuid references public.crew_candidates(id)
);

alter table public.mails enable row level security;
create policy "mails_all" on public.mails for all
  using (exists (select 1 from public.systems s where s.id = mails.system_id and s.auth_id = auth.uid()));


-- ═══════════════════════════════════════════
-- 8. ACHIEVEMENTS
-- ═══════════════════════════════════════════
create table public.achievements (
  id          text primary key,
  title       text not null,
  description text not null default '',
  category    text not null
);

create table public.user_achievements (
  system_id      uuid references public.systems(id) on delete cascade,
  achievement_id text references public.achievements(id),
  unlocked_at    timestamptz not null default now(),
  primary key (system_id, achievement_id)
);


-- ═══════════════════════════════════════════
-- 9. SESSIONS (race results)
-- ═══════════════════════════════════════════
create table public.sessions (
  id                  uuid primary key default gen_random_uuid(),
  user_id             uuid references public.profiles(id) on delete cascade,
  system_id           uuid references public.systems(id) on delete cascade,
  track               text not null default '',
  car                 text not null default '',
  date                timestamptz not null default now(),
  session_type        text not null default 'Race',
  lap_count           int not null default 0,
  total_laps          int not null default 0,
  clean_laps          int not null default 0,
  best_lap_time       double precision,
  best_lap_ms         int,
  average_lap_time    double precision not null default 0,
  average_delta       double precision not null default 0,
  coaching_score      double precision not null default 0,
  duration_seconds    int not null default 0,
  qualifying_position int,
  finish_position     int,
  is_demo             boolean not null default true,
  is_live             boolean not null default false,
  ended_at            timestamptz,
  created_at          timestamptz not null default now()
);

alter table public.sessions enable row level security;
create policy "sessions_select" on public.sessions for select
  using (auth.uid() = user_id or exists (select 1 from public.systems s where s.id = sessions.system_id and s.auth_id = auth.uid()));
create policy "sessions_insert" on public.sessions for insert
  with check (auth.uid() = user_id or exists (select 1 from public.systems s where s.id = sessions.system_id and s.auth_id = auth.uid()));
create policy "sessions_update" on public.sessions for update
  using (auth.uid() = user_id or exists (select 1 from public.systems s where s.id = sessions.system_id and s.auth_id = auth.uid()));


-- ═══════════════════════════════════════════
-- 10. SESSION LAPS (from v1 schema)
-- ═══════════════════════════════════════════
create table public.session_laps (
  id                text primary key,
  session_id        uuid references public.sessions(id) on delete cascade,
  lap_number        int not null,
  lap_time          double precision not null,
  sector_1          double precision not null,
  sector_2          double precision not null,
  sector_3          double precision not null,
  delta             double precision not null default 0,
  top_speed         double precision not null default 0,
  consistency_score double precision not null default 0
);

alter table public.session_laps enable row level security;
create policy "session_laps_select" on public.session_laps for select
  using (exists (select 1 from public.sessions s where s.id = session_laps.session_id and s.user_id = auth.uid()));
create policy "session_laps_insert" on public.session_laps for insert
  with check (exists (select 1 from public.sessions s where s.id = session_laps.session_id and s.user_id = auth.uid()));


-- ═══════════════════════════════════════════
-- 11. COACHING FEEDBACK (from v1 schema)
-- ═══════════════════════════════════════════
create table public.coaching_feedback (
  id          text primary key,
  session_id  uuid references public.sessions(id) on delete cascade,
  lap_number  int not null,
  corner      text not null default '',
  category    text not null default 'general',
  severity    text not null default 'neutral',
  message     text not null,
  timestamp   timestamptz not null default now()
);

alter table public.coaching_feedback enable row level security;
create policy "coaching_feedback_select" on public.coaching_feedback for select
  using (exists (select 1 from public.sessions s where s.id = coaching_feedback.session_id and s.user_id = auth.uid()));
create policy "coaching_feedback_insert" on public.coaching_feedback for insert
  with check (exists (select 1 from public.sessions s where s.id = coaching_feedback.session_id and s.user_id = auth.uid()));


-- ═══════════════════════════════════════════
-- 12. TELEMETRY SUMMARIES
-- ═══════════════════════════════════════════
create table public.telemetry_summaries (
  id          uuid primary key default gen_random_uuid(),
  session_id  uuid references public.sessions(id) on delete cascade,
  lap_count   int not null default 0,
  best_lap    double precision,
  avg_speed   double precision,
  avg_braking double precision,
  created_at  timestamptz not null default now()
);


-- ═══════════════════════════════════════════
-- 13. LAPS (ACC/LMU live telemetry)
-- ═══════════════════════════════════════════
create table public.laps (
  id                uuid primary key default gen_random_uuid(),
  session_id        uuid not null references public.sessions(id) on delete cascade,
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

create index idx_laps_session on public.laps(session_id);

alter table public.laps enable row level security;
create policy "laps_all" on public.laps for all
  using (exists (
    select 1 from public.sessions ses
    left join public.systems sys on sys.id = ses.system_id
    where ses.id = laps.session_id
      and (ses.user_id = auth.uid() or sys.auth_id = auth.uid())
  ));


-- ═══════════════════════════════════════════
-- 14. TELEMETRY SAMPLES (time-series per lap)
-- ═══════════════════════════════════════════
create table public.telemetry_samples (
  id              uuid primary key default gen_random_uuid(),
  lap_id          uuid not null references public.laps(id) on delete cascade,
  track_position  double precision not null,
  speed_kmh       double precision,
  throttle_pct    double precision,
  brake_pct       double precision,
  gear            smallint,
  recorded_at     timestamptz not null default now()
);

create index idx_telemetry_samples_lap on public.telemetry_samples(lap_id, track_position);

alter table public.telemetry_samples enable row level security;
create policy "telemetry_all" on public.telemetry_samples for all
  using (exists (
    select 1 from public.laps l
    join public.sessions ses on ses.id = l.session_id
    left join public.systems sys on sys.id = ses.system_id
    where l.id = telemetry_samples.lap_id
      and (ses.user_id = auth.uid() or sys.auth_id = auth.uid())
  ));


-- ═══════════════════════════════════════════
-- 15. COACHING MESSAGES (live + post-session)
-- ═══════════════════════════════════════════
create table public.coaching_messages (
  id          uuid primary key default gen_random_uuid(),
  session_id  uuid not null references public.sessions(id) on delete cascade,
  lap_number  int,
  message     text not null,
  category    text not null default 'general',
  severity    text not null default 'info',
  is_live     boolean not null default true,
  created_at  timestamptz not null default now()
);

create index idx_coaching_session on public.coaching_messages(session_id);

alter table public.coaching_messages enable row level security;
create policy "coaching_messages_all" on public.coaching_messages for all
  using (exists (
    select 1 from public.sessions ses
    left join public.systems sys on sys.id = ses.system_id
    where ses.id = coaching_messages.session_id
      and (ses.user_id = auth.uid() or sys.auth_id = auth.uid())
  ));


-- ═══════════════════════════════════════════
-- 16. APP SETTINGS
-- ═══════════════════════════════════════════
create table public.app_settings (
  system_id          uuid primary key references public.systems(id) on delete cascade,
  ai_beep_before     boolean not null default true,
  ai_beep_after      boolean not null default false,
  demo_mode          boolean not null default true,
  subscription_plan  text not null default 'Pro'
);


-- ═══════════════════════════════════════════
-- 17. SUBSCRIPTIONS
-- ═══════════════════════════════════════════
create table public.subscriptions (
  id           uuid primary key default gen_random_uuid(),
  system_id    uuid references public.systems(id) on delete cascade,
  plan         text not null default 'Pro',
  member_since timestamptz not null default now(),
  renewal_date timestamptz,
  is_active    boolean not null default true
);


-- ═══════════════════════════════════════════
-- 18. AUTO-CREATE ON SIGN-UP TRIGGER
-- ═══════════════════════════════════════════
create or replace function public.handle_new_user()
returns trigger as $$
declare
  sys_number text;
begin
  sys_number := lpad(floor(random() * 10000)::text, 4, '0');

  -- Create profile
  insert into public.profiles (id, email, display_name, team_name, country, created_at)
  values (
    new.id,
    new.email,
    coalesce(new.raw_user_meta_data->>'display_name', ''),
    coalesce(new.raw_user_meta_data->>'team_name', ''),
    coalesce(new.raw_user_meta_data->>'country', ''),
    now()
  )
  on conflict (id) do update set email = excluded.email;

  -- Create system record
  insert into public.systems (auth_id, system_number, driver_name, team_name, country)
  values (
    new.id,
    sys_number,
    coalesce(new.raw_user_meta_data->>'display_name', ''),
    coalesce(new.raw_user_meta_data->>'team_name', ''),
    coalesce(new.raw_user_meta_data->>'country', '')
  );

  -- Create user settings
  insert into public.user_settings (user_id)
  values (new.id)
  on conflict (user_id) do nothing;

  return new;
end;
$$ language plpgsql security definer;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();
