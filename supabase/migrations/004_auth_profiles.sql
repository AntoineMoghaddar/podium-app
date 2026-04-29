-- Pod1um.ai — Auth & Profile Integration
-- Run this in Supabase SQL Editor

-- ═══════════════════════════════════════════
-- 1. EXTEND PROFILES (from 001) with missing fields
-- ═══════════════════════════════════════════
alter table public.profiles
  add column if not exists team_name text not null default '',
  add column if not exists country   text not null default '';

-- ═══════════════════════════════════════════
-- 2. LINK SYSTEMS (from 002) to auth users
-- ═══════════════════════════════════════════
alter table public.systems
  add column if not exists auth_id uuid references auth.users(id) on delete cascade;

create unique index if not exists idx_systems_auth_id on public.systems(auth_id);

-- ═══════════════════════════════════════════
-- 3. RLS on SYSTEMS table
-- ═══════════════════════════════════════════
alter table public.systems enable row level security;

create policy "Users can view own system"
  on public.systems for select
  using (auth.uid() = auth_id);

create policy "Users can update own system"
  on public.systems for update
  using (auth.uid() = auth_id);

create policy "Users can insert own system"
  on public.systems for insert
  with check (auth.uid() = auth_id);

-- ═══════════════════════════════════════════
-- 4. ENSURE sessions table has system_id column
--    (migration 001 uses user_id, migration 002 uses system_id)
-- ═══════════════════════════════════════════
alter table public.sessions
  add column if not exists system_id uuid references public.systems(id) on delete cascade;

-- ═══════════════════════════════════════════
-- 5. RLS on v2 tables that reference system_id
-- ═══════════════════════════════════════════

-- Sessions
alter table public.sessions enable row level security;

drop policy if exists "Users can view own v2 sessions" on public.sessions;
create policy "Users can view own v2 sessions"
  on public.sessions for select
  using (
    exists (
      select 1 from public.systems s
      where s.id = sessions.system_id
        and s.auth_id = auth.uid()
    )
  );

drop policy if exists "Users can insert own v2 sessions" on public.sessions;
create policy "Users can insert own v2 sessions"
  on public.sessions for insert
  with check (
    exists (
      select 1 from public.systems s
      where s.id = sessions.system_id
        and s.auth_id = auth.uid()
    )
  );

drop policy if exists "Users can update own v2 sessions" on public.sessions;
create policy "Users can update own v2 sessions"
  on public.sessions for update
  using (
    exists (
      select 1 from public.systems s
      where s.id = sessions.system_id
        and s.auth_id = auth.uid()
    )
  );

-- Laps
alter table public.laps enable row level security;

create policy "Users can manage own laps"
  on public.laps for all
  using (
    exists (
      select 1 from public.sessions ses
      join public.systems sys on sys.id = ses.system_id
      where ses.id = laps.session_id
        and sys.auth_id = auth.uid()
    )
  );

-- Telemetry samples
alter table public.telemetry_samples enable row level security;

create policy "Users can manage own telemetry"
  on public.telemetry_samples for all
  using (
    exists (
      select 1 from public.laps l
      join public.sessions ses on ses.id = l.session_id
      join public.systems sys on sys.id = ses.system_id
      where l.id = telemetry_samples.lap_id
        and sys.auth_id = auth.uid()
    )
  );

-- Coaching messages
alter table public.coaching_messages enable row level security;

create policy "Users can manage own coaching"
  on public.coaching_messages for all
  using (
    exists (
      select 1 from public.sessions ses
      join public.systems sys on sys.id = ses.system_id
      where ses.id = coaching_messages.session_id
        and sys.auth_id = auth.uid()
    )
  );

-- Mails
alter table public.mails enable row level security;

create policy "Users can manage own mails"
  on public.mails for all
  using (
    exists (
      select 1 from public.systems s
      where s.id = mails.system_id
        and s.auth_id = auth.uid()
    )
  );

-- ═══════════════════════════════════════════
-- 5. UPDATE TRIGGER: create profile + system on sign-up
-- ═══════════════════════════════════════════
create or replace function public.handle_new_user()
returns trigger as $$
declare
  sys_number text;
begin
  -- Generate a random 4-digit system number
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
  on conflict (id) do update set
    email = excluded.email;

  -- Create system record linked to auth user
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
