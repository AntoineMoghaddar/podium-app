    -- Pod1um.ai MVP Schema
    -- Run this in the Supabase SQL Editor (Dashboard > SQL Editor)

    -- ═══════════════════════════════════════════
    -- 1. PROFILES
    -- ═══════════════════════════════════════════
    create table if not exists public.profiles (
      id            uuid primary key references auth.users(id) on delete cascade,
      email         text not null default '',
      display_name  text not null default '',
      preferred_car text not null default 'Porsche 911 GT3 R',
      preferred_track text not null default 'Spa-Francorchamps',
      driving_level text not null default 'Intermediate',
      coaching_style text not null default 'Balanced',
      avatar_url    text,
      created_at    timestamptz not null default now()
    );

    alter table public.profiles enable row level security;

    create policy "Users can view own profile"
      on public.profiles for select
      using (auth.uid() = id);

    create policy "Users can update own profile"
      on public.profiles for update
      using (auth.uid() = id);

    create policy "Users can insert own profile"
      on public.profiles for insert
      with check (auth.uid() = id);

    -- ═══════════════════════════════════════════
    -- 2. SESSIONS
    -- ═══════════════════════════════════════════
    create table if not exists public.sessions (
      id               text primary key,
      user_id          uuid not null references public.profiles(id) on delete cascade,
      track            text not null,
      car              text not null,
      date             timestamptz not null default now(),
      lap_count        int not null default 0,
      best_lap_time    double precision not null default 0,
      average_lap_time double precision not null default 0,
      average_delta    double precision not null default 0,
      coaching_score   double precision not null default 0,
      duration_seconds int not null default 0,
      is_demo          boolean not null default true,
      created_at       timestamptz not null default now()
    );

    alter table public.sessions enable row level security;

    create policy "Users can view own sessions"
      on public.sessions for select
      using (auth.uid() = user_id);

    create policy "Users can insert own sessions"
      on public.sessions for insert
      with check (auth.uid() = user_id);

    -- ═══════════════════════════════════════════
    -- 3. SESSION LAPS
    -- ═══════════════════════════════════════════
    create table if not exists public.session_laps (
      id                text primary key,
      session_id        text not null references public.sessions(id) on delete cascade,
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

    create policy "Users can view own session laps"
      on public.session_laps for select
      using (
        exists (
          select 1 from public.sessions s
          where s.id = session_laps.session_id
            and s.user_id = auth.uid()
        )
      );

    create policy "Users can insert own session laps"
      on public.session_laps for insert
      with check (
        exists (
          select 1 from public.sessions s
          where s.id = session_laps.session_id
            and s.user_id = auth.uid()
        )
      );

    -- ═══════════════════════════════════════════
    -- 4. COACHING FEEDBACK
    -- ═══════════════════════════════════════════
    create table if not exists public.coaching_feedback (
      id          text primary key,
      session_id  text not null references public.sessions(id) on delete cascade,
      lap_number  int not null,
      corner      text not null default '',
      category    text not null default 'general',
      severity    text not null default 'neutral',
      message     text not null,
      timestamp   timestamptz not null default now()
    );

    alter table public.coaching_feedback enable row level security;

    create policy "Users can view own coaching feedback"
      on public.coaching_feedback for select
      using (
        exists (
          select 1 from public.sessions s
          where s.id = coaching_feedback.session_id
            and s.user_id = auth.uid()
        )
      );

    create policy "Users can insert own coaching feedback"
      on public.coaching_feedback for insert
      with check (
        exists (
          select 1 from public.sessions s
          where s.id = coaching_feedback.session_id
            and s.user_id = auth.uid()
        )
      );

    -- ═══════════════════════════════════════════
    -- 5. USER SETTINGS
    -- ═══════════════════════════════════════════
    create table if not exists public.user_settings (
      user_id             uuid primary key references public.profiles(id) on delete cascade,
      demo_mode           boolean not null default true,
      dark_mode           boolean not null default true,
      coaching_intensity  text not null default 'medium',
      audio_feedback      boolean not null default false,
      units               text not null default 'metric'
    );

    alter table public.user_settings enable row level security;

    create policy "Users can view own settings"
      on public.user_settings for select
      using (auth.uid() = user_id);

    create policy "Users can upsert own settings"
      on public.user_settings for insert
      with check (auth.uid() = user_id);

    create policy "Users can update own settings"
      on public.user_settings for update
      using (auth.uid() = user_id);

    -- ═══════════════════════════════════════════
    -- Auto-create profile on sign-up
    -- ═══════════════════════════════════════════
    create or replace function public.handle_new_user()
    returns trigger as $$
    begin
      insert into public.profiles (id, email, display_name, created_at)
      values (
        new.id,
        new.email,
        coalesce(new.raw_user_meta_data->>'display_name', ''),
        now()
      );
      insert into public.user_settings (user_id)
      values (new.id);
      return new;
    end;
    $$ language plpgsql security definer;

    drop trigger if exists on_auth_user_created on auth.users;
    create trigger on_auth_user_created
      after insert on auth.users
      for each row execute function public.handle_new_user();
