# Pod1um.ai — AI Sim Racing Assistant MVP

An immersive Flutter demo app for Pod1um.ai, an AI-powered sim racing assistant platform.

## Quick Start

```bash
# 1. Install Flutter SDK (3.2+) if not installed
# https://docs.flutter.dev/get-started/install

# 2. Install dependencies
flutter pub get

# 3. Run the app
flutter run
```

On launch, the splash screen transitions to a welcome screen. Tap **"Start system"**, enter any 4-digit code (e.g. `4521`), and you're in.

## App Flow

```
Splash → Welcome → System Login (4-digit code) → System Ready → Home
                                                                  ↓
                                          ┌───────────────────────┼────────────────┐
                                          ↓                       ↓                ↓
                                      HQ (Hub)              Race Flow         Telemetry
                                          ↓                       ↓                ↓
                                 ┌────────┼────────┐      Track Select        Session List
                                 ↓        ↓        ↓      Qualifying          Detail + Charts
                               Team     Mail  Achievements  Live Race
                               ↓                          Performance
                          Hire Flow
                          Questionnaire
```

## Project Structure

```
lib/
├── main.dart
├── app/
│   ├── app.dart                # MaterialApp.router
│   ├── router.dart             # GoRouter with all routes
│   └── theme/
│       ├── app_colors.dart     # Color palette
│       └── app_theme.dart      # Dark theme config
├── core/
│   ├── constants/              # App constants
│   ├── extensions/             # Context helpers
│   └── widgets/                # 8 reusable widgets
├── data/
│   ├── models/                 # 8 domain models
│   ├── mock/                   # Demo data service
│   └── repositories/           # 8 Riverpod providers
├── features/
│   ├── splash/                 # Boot + thinking screens
│   ├── auth/                   # Welcome, system login, ready
│   ├── home/                   # Swipeable home pages
│   ├── hq/                     # HQ circular menu hub
│   ├── race/                   # Track select, qualifying, live, performance
│   ├── telemetry/              # Session list + detail charts
│   ├── flags/                  # Full-screen flag alerts
│   ├── mail/                   # Inbox + applicant detail
│   ├── achievements/           # Badge grid by category
│   ├── team/                   # Crew slots + hire questionnaire
│   └── settings/               # Personal, system, subscription
└── supabase/
    └── supabase_client.dart    # Optional Supabase wrapper
```

## Key Design Decisions

- **No bottom nav** — Uses HQ hub + direct CTA buttons (matches the immersive design)
- **System number login** — Custom keypad, not email/password
- **Full-screen pages** — Home uses PageView with character background gradients
- **Demo mode by default** — All data is mocked; works without Supabase
- **Pill buttons** — StadiumBorder on all CTAs
- **Dark motorsport theme** — Black backgrounds, cyan accent, thin borders

## Tech Stack

- Flutter + Dart
- flutter_riverpod (state management)
- go_router (navigation)
- fl_chart (telemetry charts)
- google_fonts (Inter typeface)
- supabase_flutter (optional backend)

## Routes

| Route | Screen |
|-------|--------|
| `/splash` | Boot screen |
| `/welcome` | Welcome with "Start system" |
| `/system-login` | 4-digit code entry |
| `/system-ready` | Success confirmation |
| `/home` | Swipeable home pages |
| `/hq` | HQ circular menu |
| `/race/tracks` | Track selection |
| `/race/qualifying` | Qualifying result |
| `/race/live` | Live race timer |
| `/race/performance` | Post-race summary |
| `/telemetry/sessions` | Session list |
| `/telemetry/detail/:id/:metric` | Telemetry chart detail |
| `/flags/:type` | Flag alert overlay |
| `/mail` | Mail inbox |
| `/mail/:id` | Mail detail / applicant |
| `/achievements` | Badge grid |
| `/team` | Crew roster |
| `/team/hire/intro` | Hire flow intro |
| `/team/hire/questionnaire` | 6-step questionnaire |
| `/team/hire/results` | Results confirmation |
| `/settings/personal` | Personal info |
| `/settings/system` | System toggles |
| `/settings/subscription` | Plan info |

## Supabase (Optional)

Credentials are pre-configured in `main.dart`. To set up the database:

1. Go to your Supabase SQL Editor
2. Run `supabase/migrations/002_v2_schema.sql`

The app runs fully in demo mode without Supabase.
