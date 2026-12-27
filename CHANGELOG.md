# Changelog

All notable changes to Glyph will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.8] - 2026-12-27

### Changed
- **Browse card**: state badge (NEW/LEARNING/MATURE) now flows **inline with tags** in the same Wrap — appears as just another tag pill instead of a separate element on the right

## [1.0.7] - 2026-12-27

### Fixed
- **Browse card badge alignment** — NEW/LEARNING/MATURE badge and kebab menu now align to the top of the card (with the first line of tags) instead of being vertically centered when tags wrap to multiple lines

## [1.0.6] - 2026-12-27

### Added
- **Retention rate stat card** — added as 6th card in deck preview stats row (was only in Performance panel). Shows percentage with color coding (green ≥60%, red <60%). Grid is now 3+3 on mobile, 6-in-a-row on desktop

## [1.0.5] - 2026-12-27

### Fixed
- **Study header cramped on mobile** — stats (total · new · due) now wrap to a second row on narrow screens instead of squeezing the deck title
- **Swipe gesture reliability** — now uses drag distance + velocity (was velocity-only with unused start position tracking). Swipe **right** to advance to next card after answering

## [1.0.3] - 2026-12-27

### Fixed
- **Mobile layout** — deck preview page was desktop-only, cramped on phones
  - Stat cards: 5-in-a-row caused text wrapping ("TOTA L", "LEAR NING") — now 3+2 grid on narrow screens
  - Charts: donut + performance panel now stack vertically on narrow screens instead of side-by-side
  - Donut chart: legend wraps below the chart on very narrow screens
  - Reviews chart: shows 7 days instead of 14 on mobile, larger day labels
  - Due forecast: larger day labels on mobile

## [1.0.2] - 2026-12-27

### Fixed
- **Android: database path crash** — `FileSystemException: path = '/home' (Read-only file system)`
  - `DatabaseProvider` used `Platform.script` + hardcoded `/home/...` path, which is the read-only APK install location on Android
  - Now uses `path_provider`'s `getApplicationDocumentsDirectory()` on Android/iOS
  - Desktop (Linux/macOS/Windows) still uses the monorepo `data/` directory shared with `dart_server`
  - `MediaHelper` and `NoteImage` updated for async data directory resolution
- **Android: JetBrains Mono font not loading**
  - `google_fonts` downloaded fonts at runtime from Google servers, failing silently on Android
  - Font files are now bundled as assets (`assets/fonts/`), works offline
  - Removed `google_fonts` dependency

## [1.0.1] - 2026-12-27

### Added
- CI/CD release workflow (`.github/workflows/release.yml`)
  - Triggered on `v*` tags
  - Builds Android ARM64 APK and Linux x64 bundle
  - Creates GitHub release with both artifacts

### Fixed
- CI: switched from Flutter stable 3.35.7 (Dart 3.9.2) to master channel for Dart `^3.14.3` support
- CI: fixed `flutter create` command (removed `--project-name` that was recreating the project)

## [1.0.0] - 2026-12-27

### Added
- Initial release
- Spaced-repetition flashcard app with MCQ-style notes
- FSRS-6 scheduling algorithm
- Multiple frontends: Flutter desktop/mobile + React web
- Shared Dart core engine (`dart_engine`) with Drift/SQLite
- REST API server (`dart_server`) for React frontend
- Terminal CRT theme (green phosphor, scanlines)
- Markdown + LaTeX math rendering
- Note image/media support
- Deck import/export (JSON)
- Tag management
