# Contributing

Practical checklists for keeping **QuibSpace** consistent across Flutter, local Drift storage, and the Laravel backend.

## Adding a New Tool

1. Create a folder under `lib/screens/tools/<tool_name>/`.
2. Register the route in `lib/core/routes/app_routes.dart`.
3. Add the tool card/entry to `lib/screens/tools/_tools_screen.dart`.
4. Support both light and dark themes using `AppColors` and `AppTypography`.
5. Update `README.md` with the new tool and route.

## Adding a New Game

1. Create a folder under `lib/screens/games/<game_name>/` including a theme-aware `CustomPainter` preview widget.
2. Register the route in `lib/core/routes/app_routes.dart`.
3. Persist progress/high scores using the `GameSaves` Drift table with a unique `gameKey`.
4. Update `README.md`.

## Adding a SQripture AI Insight Language

1. Add a new `AiLocalePack` in `lib/core/ai/quib_ai_locales.dart` keyed by the Bible JSON language prefix (e.g., `fr`, `de`, `id`).
2. Wire the code into `aiLocaleFor(String languageCode)`.
3. Ensure theme keywords, discourse markers, and word-study lexicon entries match natural words in that Bible translation.
4. Update `README.md` with the added language.

## Modifying Drift or Laravel Database Schema

1. Update the Drift table under `lib/data/local/tables/` and bump `schemaVersion` (+ `onUpgrade`) in `lib/data/local/app_database.dart`.
2. Regenerate Drift code: `dart run build_runner build --delete-conflicting-outputs`.
3. Update `lib/data/remote/cloud_sync_service.dart` (`_collectLocalData` and `_applyRemoteData`).
4. Update `backend/database/migrations/`, `backend/database/infinityfree_schema.sql`, and `backend/app/Http/Controllers/Api/SyncController.php`.
5. Verify MySQL/MariaDB compatibility (no defaults on `TEXT`/`LONGTEXT`, no `->change()` inside `Schema::create`, UUID foreign keys for `users.id`).
6. Update `README.md` (and `ARCHITECTURE.md` if the table contract changed).

## Updating the Launcher Icon

1. Replace `assets/images/quibspace-logo.svg`.
2. Rasterize with a **white (`#FFFFFF`)** background across Android (legacy + adaptive foreground + `values/colors.xml`), iOS (opaque RGB, no alpha channel), macOS, Web (icons + `manifest.json` `background_color`/`theme_color`), and Windows (`app_icon.ico`).
3. Keep existing iOS/macOS `Contents.json` filenames and dimensions intact.

## Verification Before Finishing

- Run `flutter analyze` and `flutter test`.
- If `backend/` changed, run `composer test` inside `backend/`.
- Confirm `README.md` reflects every code change.
