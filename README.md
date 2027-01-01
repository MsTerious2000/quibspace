# QuibSpace

**QuibSpace — Tools and Games** is a cross-platform Flutter app that brings everyday utilities and classic casual games together in one workspace, backed by local-first SQLite storage and optional Google Sign-In cloud sync.

## Features

### Tools

| Tool | Route | Description |
| --- | --- | --- |
| **CalQNote** | `/calqnote` | Calculator × Notepad with compact line spacing, dedicated editor screen, and local persistence |
| **ForeQast** | `/foreqast` | Weather tool |
| **FreQuency** | `/frequency` | Tuner and metronome using pitch detection and audio I/O |
| **Qolor** | `/qolor` | Color picker (HEX, RGB, HSV, HSL, OKLCH) |
| **Qompass** | `/qompass` | Compass tool |
| **Qonnection** | `/qonnection` | Internet speed tester with radial speedometer gauge and throughput sparkline |
| **Qonvert** | `/qonvert` | Unit & currency converter |
| **SQan** | `/sqan` | QR & barcode scanner/generator |
| **SQripture** | `/sqripture` | Multi-version Holy Bible with 141 offline translations and localized offline AI Insights (`en`, `ceb`, `tl`, `es`, `pt`) |
| **TasQ** | `/tasq` | To-do list with task lists and checklist items |

### Games

All game cards render live, theme-aware previews using each game's own `CustomPainter`.

- **2048** (`/2048`)
- **Flappy Bird** (`/flappybird`)
- **Solitaire** (`/solitaire`)
- **Sudoku** (`/sudoku`)
- **Tic-Tac-Toe** (`/tictactoe`)
- **T-Rex Runner** (`/trexrunner`)

### Platform & App Capabilities

- **Animated splash screen** (`/splash`) displaying the transparent QuibSpace logo with a smooth hammer-strike bounce animation (~2.6s total) and `"QuibSpace: Tools & Games"` before entering Home
- **Consistent `Blinker` typography** across the entire app, including `TabBarThemeData` for tool tabs, all Material text slots, and tabular numeric readouts via `AppTypography.mono`
- **4-tab navigation** via `go_router`: Home, Tools, Games, and Settings
- **Recent items** tracking on the Home screen (up to 3 recent tools and 3 recent games separately, with tool title colors matching the Tools screen)
- **Settings** includes Coming soon dialogs for **QuibSpace Pro**, **Support and Community**, and **About**, plus a **Website** link (`https://quibspace.clasenbiz.com/`, temporary)
- **Local-first storage** with Drift (`quibspace_db` tables: `Users`, `Tasqs`, `TasqItems`, `CalQNotes`, `GameSaves`)
- **Google Sign-In & Cloud Sync** (`/account`, merged with Data & Storage) powered by the companion Laravel API
- **Light, dark, and system themes** (`/preferences`)
- **Google Mobile Ads** (banner and rewarded ads with consent initialization on Android and iOS; test IDs are used automatically in debug/profile builds)

## Tech Stack

- **Flutter / Dart** (`^3.14.0`)
- **State & Routing**: Riverpod (`flutter_riverpod`, `riverpod`), `go_router`
- **Persistence & Networking**: Drift (`drift`, `drift_flutter`), `dio`, `shared_preferences`, `flutter_secure_storage`
- **UI & Assets**: `material_ui`, `cupertino_ui`, `google_fonts`, `lucide_icons_flutter`, `cached_network_image`
- **Device & Tooling Packages**: `geolocator`, `flutter_compass`, `connectivity_plus`, `speed_test_dart_plus`, `pitch_detector_dart`, `audioplayers`, `record`
- **Auth & Ads**: `google_sign_in`, `google_mobile_ads`, `flutter_dotenv`
- **Backend (`backend/`)**: PHP `^8.3`, Laravel `^13.0`, Laravel Sanctum `^4.5`, `google/apiclient`

## Project Structure

```text
quibspace/
├── assets/
│   ├── app.env                  # Environment configuration (see below)
│   └── bible/                   # Offline Bible translations & index files
├── backend/                     # Companion Laravel API (auth & sync)
│   ├── docker/
│   │   └── start.sh             # Container startup script (port bind, caches, optional migrate)
│   ├── .dockerignore            # Excludes secrets, vendor, archives & logs from Docker image
│   ├── Dockerfile               # Production PHP 8.4 + Apache image for Render
│   └── database/
│       └── infinityfree_schema.sql # TiDB Cloud / MySQL 8.0+ / MariaDB import script
├── lib/
│   ├── core/                    # Constants, routes, theme, AI engine, ad services, debug-only error logger, shared widgets
│   ├── data/                    # Drift DB, tables, repositories, providers, remote sync/auth
│   ├── screens/
│   │   ├── games/               # 2048, Flappy Bird, Solitaire, Sudoku, Tic-Tac-Toe, T-Rex Runner
│   │   ├── settings/            # Account, Preferences, Data Sync
│   │   └── tools/               # CalQNote, ForeQast, FreQuency, Qompass, Qonnection, SQan, SQripture, TasQ
│   └── main.dart                # App entry point
├── site/
│   ├── favicon.svg              # Clean QuibSpace vector favicon (metadata stripped)
│   ├── index.html               # Single-page promotional website (Blinker font, QuibSpace title coloring, sticky-header scroll offset, `/` home link, Download buttons, matching tool icons, live canvas game paintings, light/dark toggle, email & WhatsApp contact)
│   ├── privacy-policy.html      # Beta Privacy Policy (plain-language, matching theme, QuibSpace title coloring & toggle)
│   └── terms-and-conditions.html # Beta Terms & Conditions (no-licenses beta notice, matching theme, QuibSpace title coloring & toggle)
├── test/                        # Widget and unit tests
├── AGENTS.md                    # Instructions for AI coding agents
├── ARCHITECTURE.md              # Technical architecture & sync contract
├── CONTRIBUTING.md              # Checklists for adding tools, games, locales & DB changes
└── pubspec.yaml
```

## Getting Started

### Prerequisites

- Flutter SDK supporting Dart `^3.14.0`
- For the optional sync backend: PHP `^8.3`, Composer, and Node.js / npm

### Environment Variables

The Flutter app loads `assets/app.env` at startup via `flutter_dotenv`:

```env
API_BASE_URL=
GOOGLE_SERVER_CLIENT_ID_WEB=
ADMOB_AD_UNIT_ID=
ADMOB_BANNER_IOS=
ADMOB_REWARDED_ANDROID=
ADMOB_REWARDED_IOS=
```

### Run the Flutter App

```bash
flutter pub get
dart run build_runner build
flutter run
```

Run tests with:

```bash
flutter test
```

### Run the Backend (Optional)

The Laravel API in `backend/` provides Google authentication and sync endpoints:

- `POST /api/auth/google`
- `GET /api/me` *(Sanctum auth)*
- `POST /api/logout` *(Sanctum auth)*
- `POST /api/sync` *(Sanctum auth)*

```bash
cd backend
composer setup
composer dev
```

Run backend tests with:

```bash
composer test
```
