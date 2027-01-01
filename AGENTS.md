# AGENTS.md

Instructions for AI coding agents and contributors working on **QuibSpace — Tools & Games**.

## Project Snapshot

- **App**: Cross-platform Flutter app (`quibspace`, Dart SDK `^3.14.0`) combining everyday utilities and casual games.
- **State & Navigation**: Riverpod (`flutter_riverpod`, `riverpod`) + `go_router`.
- **UI**: `material_ui`, `cupertino_ui`, `google_fonts` (`Blinker` across the entire app, including `AppTypography.mono` with tabular figures), `lucide_icons_flutter`.
- **Persistence**: Local-first SQLite via Drift (`quibspace_db`), plus `shared_preferences` and `flutter_secure_storage`.
- **Backend (`backend/`)**: Laravel `^13.0` (PHP `^8.3`), Sanctum `^4.5`, `google/apiclient` for Google Sign-In and optional cloud sync.
- **Companion Docs**:
  - [README.md](README.md) — Public overview, features, tech stack, and setup.
  - [ARCHITECTURE.md](ARCHITECTURE.md) — Data layer, Drift/Laravel sync contract, SQripture AI Engine, and hosting notes.
  - [CONTRIBUTING.md](CONTRIBUTING.md) — Checklists for adding tools, games, locales, and database changes.

## Directory Map

```text
quibspace/
├── assets/
│   ├── app.env                  # Loaded at startup via flutter_dotenv (do not commit secrets)
│   ├── bible/                   # 141 offline Bible JSON translations + book_names.json + index.json
│   └── images/
│       └── quibspace-logo.svg   # Master vector logo source
├── backend/                     # Companion Laravel API (auth & sync)
│   ├── app/Http/Controllers/Api/
│   └── database/
│       ├── migrations/          # MySQL/MariaDB-compatible migrations
│       └── infinityfree_schema.sql
├── lib/
│   ├── core/
│   │   ├── ai/                  # QuibAiEngine + localized packs (quib_ai_locales.dart)
│   │   ├── constants/           # Storage keys, app constants
│   │   ├── routes/              # go_router routes (AppRoutes)
│   │   ├── theme/               # AppColors, AppTypography
│   │   └── widgets/             # Shared UI widgets (e.g., TitleRichText)
│   ├── data/
│   │   ├── local/               # Drift AppDatabase & table definitions
│   │   ├── remote/              # LaravelAuthApi, CloudSyncService, sync metadata
│   │   └── repositories/        # Feature repositories
│   └── screens/
│       ├── games/               # 2048, Flappy Bird, Solitaire, Sudoku, Tic-Tac-Toe, T-Rex Runner
│       ├── settings/            # Account, Preferences, Data Sync
│       └── tools/               # CalQNote, ForeQast, FreQuency, Qompass, Qonnection, SQan, SQripture, TasQ
└── test/
```

## Common Commands

```bash
# Flutter
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
flutter run

# Laravel backend
cd backend
composer setup
composer dev
composer test
```

## Coding & Architecture Rules

1. **Preserve UI Packages, Blinker Font & Theme Helpers**: Use `material_ui` (matching existing imports), `AppColors` (`lib/core/theme/app_colors.dart`), and `AppTypography.mono(...)` (`lib/core/theme/app_typography.dart`). **All fonts in tools and games across the app must use `Blinker`** (use `FontFeature.tabularFigures()` via `AppTypography.mono` where numeric alignment is needed). Support both light and dark themes.
2. **Keep CalQNote Compact**: In `lib/screens/tools/calqnote/`, keep `CalQLineRow` input and `_ResultCell` vertical padding matched (`vertical: 2`) and compact line height (`height: 1.2`) to prevent excessive scrolling.
3. **Offline-First & Localized SQripture AI**: `QuibAiEngine` (`lib/core/ai/quib_ai_engine.dart`) runs 100% offline with zero external API calls. When adding or editing insight strings, put them in `lib/core/ai/quib_ai_locales.dart` so insights match the active Bible version's `languageCode` (`en`, `ceb`, `tl`, `es`, `pt`).
4. **Drift & Laravel Schema Parity**:
   - Drift tables live in `lib/data/local/tables/` with `PRAGMA foreign_keys = ON` enabled in `AppDatabase.migration.beforeOpen`.
   - When modifying a synced table or field, update **all four** places together:
     1. Drift table & `app_database.dart` (bump `schemaVersion` + add `onUpgrade` if existing local DBs change; re-run `build_runner`).
     2. `lib/data/remote/cloud_sync_service.dart` (`_collectLocalData` and `_applyRemoteData`).
     3. `backend/database/migrations/` AND `backend/database/infinityfree_schema.sql`.
     4. `backend/app/Http/Controllers/Api/SyncController.php` validation rules.
   - Keep Laravel migrations MySQL/MariaDB compatible:
     - Never put `->default(...)` on `TEXT`/`LONGTEXT`/`BLOB` columns.
     - Never call `->change()` inside `Schema::create(...)`.
     - Use `uuid`/`char(36)` consistently for foreign keys referencing `users.id`.
5. **Launcher Icons**:
   - Source SVG: `assets/images/quibspace-logo.svg`.
   - Background color: **white (`#FFFFFF`)** across Android (`colors.xml`), iOS (opaque `Format24bppRgb`, no alpha channel), macOS, Web (`manifest.json` + icons), and Windows (`app_icon.ico`).
   - Do not modify iOS/macOS `Contents.json` filenames or sizes when regenerating icons.
6. **Secrets & Environment**:
   - Never read, print, hardcode, or commit secrets from `.env` or `assets/app.env`.
7. **Minimal, Focused Changes**:
   - Do not reformat unrelated files or add unnecessary pub/composer dependencies.
   - Verify edits with `flutter analyze` (and `flutter test` / `composer test` when applicable) before wrapping up.
8. **Update `README.md`**: `README.md` must always be updated for every code change.
9. **Update Privacy Policy & Terms and Conditions**: Always review and update `site/privacy-policy.html` and `site/terms-and-conditions.html` whenever there are major changes or updates—such as adding or removing tools/games, changing permissions, data storage/collection, cloud sync or authentication, ads, QuibSpace Pro/pricing, licenses, hosting, or moving out of beta.
