-- Pod1um.ai Demo Seed Data
-- Run AFTER creating a test user and updating the UUID below.
--
-- Steps:
-- 1. Sign up a user in the app or via Supabase Dashboard > Authentication
-- 2. Copy the user UUID
-- 3. Replace 'YOUR_USER_UUID' below with that UUID
-- 4. Run this in Supabase SQL Editor

-- Example UUID (replace with your actual user ID):
-- set session my.user_id = 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee';

DO $$
DECLARE
  uid uuid := 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee'; -- REPLACE THIS
BEGIN

-- Upsert profile
INSERT INTO public.profiles (id, email, display_name, preferred_car, preferred_track, driving_level, coaching_style, created_at)
VALUES (uid, 'demo@pod1um.ai', 'Alex Racer', 'Porsche 911 GT3 R', 'Spa-Francorchamps', 'Intermediate', 'Balanced', '2026-01-15T00:00:00Z')
ON CONFLICT (id) DO UPDATE SET display_name = EXCLUDED.display_name;

-- Sessions
INSERT INTO public.sessions (id, user_id, track, car, date, lap_count, best_lap_time, average_lap_time, average_delta, coaching_score, duration_seconds, is_demo) VALUES
('demo-session-1', uid, 'Spa-Francorchamps', 'Porsche 911 GT3 R',      now() - interval '2 days',  12, 136.8, 139.2, 0.7,  87, 2400, true),
('demo-session-2', uid, 'Monza',             'Ferrari 296 GT3',         now() - interval '5 days',  10, 108.3, 110.5, 1.2,  78, 2000, true),
('demo-session-3', uid, 'Nürburgring GP',    'BMW M4 GT3',              now() - interval '8 days',  14, 115.6, 118.1, 1.5,  72, 2800, true),
('demo-session-4', uid, 'Silverstone',        'McLaren 720S GT3',       now() - interval '11 days', 9,  118.1, 120.3, 1.8,  68, 1800, true),
('demo-session-5', uid, 'Suzuka',             'Aston Martin Vantage GT3', now() - interval '14 days', 11, 122.5, 125.2, 2.1, 63, 2200, true),
('demo-session-6', uid, 'Bathurst',           'Lamborghini Huracán GT3', now() - interval '17 days', 8,  130.2, 133.7, 2.4, 58, 1600, true),
('demo-session-7', uid, 'Laguna Seca',        'Mercedes-AMG GT3',       now() - interval '20 days', 13, 92.5,  95.1,  2.8,  55, 2600, true),
('demo-session-8', uid, 'Brands Hatch',       'Audi R8 LMS GT3',       now() - interval '23 days', 10, 82.3,  85.0,  3.1,  52, 2000, true);

-- Sample laps for session 1
INSERT INTO public.session_laps (id, session_id, lap_number, lap_time, sector_1, sector_2, sector_3, delta, top_speed, consistency_score) VALUES
('s1-lap-1',  'demo-session-1', 1,  141.5, 42.3, 53.8, 45.4, 3.0,  281, 55),
('s1-lap-2',  'demo-session-1', 2,  140.2, 42.0, 53.5, 44.7, 1.7,  285, 60),
('s1-lap-3',  'demo-session-1', 3,  139.8, 41.8, 53.2, 44.8, 1.3,  288, 65),
('s1-lap-4',  'demo-session-1', 4,  139.1, 41.6, 52.9, 44.6, 0.6,  290, 70),
('s1-lap-5',  'demo-session-1', 5,  138.5, 41.4, 52.7, 44.4, 0.0,  292, 75),
('s1-lap-6',  'demo-session-1', 6,  138.3, 41.3, 52.6, 44.4, -0.2, 293, 78),
('s1-lap-7',  'demo-session-1', 7,  137.9, 41.1, 52.5, 44.3, -0.6, 295, 80),
('s1-lap-8',  'demo-session-1', 8,  137.5, 41.0, 52.3, 44.2, -1.0, 296, 82),
('s1-lap-9',  'demo-session-1', 9,  137.2, 40.9, 52.2, 44.1, -1.3, 297, 85),
('s1-lap-10', 'demo-session-1', 10, 137.0, 40.8, 52.1, 44.1, -1.5, 298, 87),
('s1-lap-11', 'demo-session-1', 11, 136.9, 40.7, 52.1, 44.1, -1.6, 299, 88),
('s1-lap-12', 'demo-session-1', 12, 136.8, 40.7, 52.0, 44.1, -1.7, 299, 90);

-- Coaching feedback
INSERT INTO public.coaching_feedback (id, session_id, lap_number, corner, category, severity, message, timestamp) VALUES
('fb-1',  'demo-session-1', 2,  'La Source',     'braking',     'warning',  'Brake 5m later into La Source',              now() - interval '2 days' + interval '5 min'),
('fb-2',  'demo-session-1', 3,  'Eau Rouge',     'apex',        'positive', 'Great apex hit at Eau Rouge',                now() - interval '2 days' + interval '8 min'),
('fb-3',  'demo-session-1', 4,  'Les Combes',    'braking',     'neutral',  'Trail brake more through Les Combes',        now() - interval '2 days' + interval '12 min'),
('fb-4',  'demo-session-1', 5,  'Rivage',        'apex',        'critical', 'Missed apex at Rivage — cost you 0.3s',      now() - interval '2 days' + interval '16 min'),
('fb-5',  'demo-session-1', 6,  '',              'consistency', 'positive', 'Good improvement in sector 2',               now() - interval '2 days' + interval '20 min'),
('fb-6',  'demo-session-2', 2,  'Bus Stop',      'turnIn',      'warning',  'Turn-in too early at Bus Stop',              now() - interval '5 days' + interval '6 min'),
('fb-7',  'demo-session-2', 3,  'Pouhon',        'throttle',    'neutral',  'Full throttle earlier out of Pouhon',        now() - interval '5 days' + interval '10 min'),
('fb-8',  'demo-session-3', 4,  'Raidillon',     'exit',        'critical', 'Exit unstable at Raidillon — smooth inputs', now() - interval '8 days' + interval '14 min'),
('fb-9',  'demo-session-3', 5,  '',              'consistency', 'positive', 'Lap times becoming more consistent',         now() - interval '8 days' + interval '18 min'),
('fb-10', 'demo-session-4', 3,  'Stavelot',      'exit',        'warning',  'Get on throttle sooner at Stavelot exit',    now() - interval '11 days' + interval '9 min'),
('fb-11', 'demo-session-5', 4,  'Malmedy',       'throttle',    'positive', 'Progressive throttle at Malmedy — well done', now() - interval '14 days' + interval '12 min'),
('fb-12', 'demo-session-5', 6,  '',              'consistency', 'neutral',  'Focus on consistency through sector 3',      now() - interval '14 days' + interval '18 min'),
('fb-13', 'demo-session-6', 3,  'Blanchimont',   'braking',     'positive', 'Braking point at Blanchimont is perfect',    now() - interval '17 days' + interval '10 min'),
('fb-14', 'demo-session-7', 5,  'Fagnes',        'exit',        'warning',  'Carrying too much speed into Fagnes',        now() - interval '20 days' + interval '15 min'),
('fb-15', 'demo-session-8', 2,  'La Source',     'exit',        'positive', 'Clean exit out of La Source — keep it up',   now() - interval '23 days' + interval '7 min');

-- Settings
INSERT INTO public.user_settings (user_id, demo_mode, dark_mode, coaching_intensity, audio_feedback, units)
VALUES (uid, true, true, 'medium', false, 'metric')
ON CONFLICT (user_id) DO NOTHING;

END $$;
