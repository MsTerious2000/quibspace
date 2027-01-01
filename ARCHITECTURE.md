# Architecture

This document captures the technical structure and cross-layer contracts of **QuibSpace**.

## Flutter App Architecture

- **Entry & Routing**: `lib/main.dart` initializes `flutter_dotenv` (`assets/app.env`), Riverpod, and `go_router` (`lib/core/routes/app_routes.dart`). Top-level navigation uses 4 tabs: Home, Tools, Games, and Settings.
- **Tool Modules** (`lib/screens/tools/`): Self-contained feature folders (controllers, views, sheets, helpers).
  - **CalQNote**: Line-based calculator + notepad backed by `CalQNotes` Drift table. Uses `CalQLineRow` with compact `height: 1.2` and matched `vertical: 2` padding on both input and result cells.
  - **SQripture**: Offline multi-version Bible reader loading JSON translations from `assets/bible/`. Naming convention is `<langCode>_<abbrev>.json` (e.g., `ceb_oapd.json`, `en_kjv.json`).
- **Game Modules** (`lib/screens/games/`): Self-contained games with theme-aware `CustomPainter` live previews. State persists via the `GameSaves` Drift table (`gameKey` identifies each game).

## SQripture Offline AI Engine

`lib/core/ai/quib_ai_engine.dart` generates deterministic, 100% offline insights from the selected verse(s):

1. Looks up an `AiLocalePack` from `lib/core/ai/quib_ai_locales.dart` using `bibleText.version.languageCode`.
2. Currently supported native packs: `en` (English), `ceb` (Cebuano), `tl` (Tagalog), `es` (Spanish), `pt` (Portuguese). Unsupported codes fall back cleanly to `en`.
3. Tokenizes using Unicode letter matching (`[\p{L}'-]+`) to handle accented and hyphenated words.
4. Scores themes, extracts word-study definitions, detects discourse markers, adds book-genre context, builds reflection questions and a prayer starter, and searches the loaded Bible translation for related cross-references.
5. Supplies localized UI labels via `SQriptureInsightLabels` to both `sqripture_insight_sheet.dart` and `SQriptureInsight.toShareText()`.

## Local-First Storage (Drift)

Database: `quibspace_db` (`lib/data/local/app_database.dart`). `PRAGMA foreign_keys = ON` is enabled in `migration.beforeOpen`.

| Table | Primary Key | Key Columns | Sync Collection |
| --- | --- | --- | --- |
| `users` | `id` (UUID) | `name`, `email`, `avatarUrl`, `authProvider`, `googleSubjectId`, `syncedAt`, `deletedAt` | — |
| `tasqs` | `id` (UUID) | `userId` (FK), `title`, `createdAt`, `updatedAt`, `syncedAt`, `deletedAt` | `tasqs` |
| `tasq_items` | `id` (UUID) | `tasqId` (FK), `rowNo`, `description`, `isCompleted`, `createdAt`, `updatedAt`, `syncedAt`, `deletedAt` | `tasq_items` |
| `calqnotes` | `id` (UUID) | `userId` (FK), `content`, `createdAt`, `updatedAt`, `syncedAt`, `deletedAt` | `calqnotes` |
| `game_saves` | `id` (UUID) | `gameKey`, `userId` (nullable FK), `stateJson`, `score`, `highScore`, `createdAt`, `updatedAt`, `syncedAt`, `deletedAt` | `game_saves` |

App settings (recent items, theme mode, SQripture reader state and bookmarks) are stored in `SharedPreferences` and synced under the `app_state` collection with `record_id = 'snapshot'`.

## Cloud Sync & Laravel Backend (`backend/`)

- **Endpoints** (`backend/routes/api.php`):
  - `POST /api/auth/google` — Exchange Google ID token for Sanctum bearer token.
  - `GET /api/me` *(Sanctum)* — Return account profile and `is_pro` status.
  - `POST /api/logout` *(Sanctum)* — Revoke current token.
  - `POST /api/sync` *(Sanctum)* — Last-write-wins sync across `tasqs`, `tasq_items`, `calqnotes`, `game_saves`, and `app_state` stored in `sync_records` (`unique(user_id, collection, record_id)`).
- **InfinityFree / Shared MySQL Notes**:
  - Use `backend/database/infinityfree_schema.sql` to import the full schema via phpMyAdmin when SSH/CLI (`php artisan migrate`) is unavailable. It pre-seeds the `migrations` table so Laravel stays aligned if moved to a VPS later.
  - Note: InfinityFree free subdomains serve a browser JS challenge (`aes.js`) on HTTP requests, which can block non-browser mobile API clients (`dio`/`http`). For production mobile sync, prefer a host that passes raw JSON API traffic directly.
