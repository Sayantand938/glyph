# AGENTS.md — Glyph Monorepo

Instructions for AI coding agents working on the Glyph project.

## Project Overview

Glyph is a spaced-repetition flashcard app (Anki-like) with MCQ-style notes.
It's a monorepo with four packages and shared assets:

```
Glyph/
├── dart_engine/    # Pure Dart core — Drift ORM, FSRS-6 scheduler, business logic
├── dart_server/    # shelf REST API exposing dart_engine over HTTP (for React)
├── react_ui/       # React 19 + Vite + Tailwind CSS 4 web frontend ( REFERENCE UI )
├── flutter_ui/     # Flutter 3.50 Linux desktop app (embeds dart_engine directly)
├── shared/icons/   # SVG icons — single source of truth for both frontends
└── data/           # Shared SQLite database (gitignored)
```

## Development Workflow

### React-First, Then Port to Flutter (with approval)

Every UI feature follows this cycle:

```
1. Build in React          →  2. Show user  →  3. User says "port it"  →  4. Port to Flutter
   (react_ui)                 (wait for         (explicit approval        (flutter_ui)
                              feedback)          required)
```

**Never port to Flutter without explicit user approval.** The user reviews the
React implementation first and decides when it's ready to port. This is a
standing rule — do not skip it.

### Typical Feature Cycle

1. **Understand the request** — read existing React + Flutter code for the area
2. **Implement in React** — build, verify with `npm run build`, show user
3. **Wait for "port it"** — do NOT start Flutter work until approved
4. **Port to Flutter** — mirror the React behavior exactly, matching:
   - Layout, spacing, colors (use `AppColors` tokens)
   - Interaction patterns (keyboard shortcuts, swipe, click behavior)
   - Visual feedback states (hover, selected, correct/wrong, etc.)
5. **Verify** — `flutter analyze` + `flutter build linux --debug`, hot restart
6. **Commit** — commit both React + Flutter changes together

### Keyboard Shortcuts (Study Page)

| Key | Action |
|-----|--------|
| `Space` | Next card (after answering) |
| `e` | Edit current note (opens AddNotePage in edit mode) |
| Swipe right | Next card (mobile/touch) |

### Current State of the App

**Working features (smoke-tested 2026-12-26, API + React UI):**
- Deck CRUD (create, rename, delete)
- Note CRUD (add, edit via `e` key, delete)
- FSRS-6 study sessions with auto-rating (correct→Good, wrong→Again)
- Study New / Study Due filters (`?filter=all|new|due` query param, wired end-to-end)
- Browse notes list with search, tags, state badges (New/Learning/Mature)
- Settings dialog (React + Flutter) — currently shows theme info only
- Note image/media support (`imagePath` column, `POST /api/media`, `GET /media/<file>`)
- Deck import/export (JSON)
- Markdown + LaTeX math rendering (`$...$` inline, `$$...$$` block)
- Tags displayed as pills above the question
- Inline stats in study header (total · new · due)
- Edit Note from study screen (press `e`)
- Terminal theme (green phosphor CRT) is the ONLY theme — the previous
  multi-theme system (liquid-glass, neo-brutalism, etc.) was removed in the
  theme rework; Rule 5's zinc/blue color tokens below predate that rework

**Known gaps / not yet built:**
- React Settings dialog is minimal (theme info only, no editable settings yet)
- dart_server test coverage is thin (3 tests for the whole REST API)
- Flutter UI running instance may predate the refactor — full restart to pick up new code

## Critical Rules

### 1. React is the Reference UI — Always Ask Before Porting to Flutter

**Before porting ANY UI to Flutter, always ask the user for approval first.**
Build the feature in React first, show the user, wait for explicit "port it"
confirmation, then implement the Flutter equivalent. Never port without asking.

### 2. Flutter Uses `material_ui` — NOT `flutter/material`

This Flutter install is CUSTOM. `package:flutter/material.dart` is DEPRECATED.
Always import `package:material_ui/material_ui.dart` instead (it's a re-export
of Flutter Material). Keep `material_ui: ^1.1.0` in pubspec.yaml.

For keyboard constants, import `package:flutter/services.dart` separately.

### 3. Shared Database — One File, Both Frontends

Both dart_server and flutter_ui use the SAME SQLite file at:
`Glyph/data/glyph.db` (resolved via `GLYPH_DB_PATH` env var or default path).

- dart_server default: `../data/glyph.db` (relative to dart_server/)
- flutter_ui default: hardcoded absolute path in `database_provider.dart`
- Override with `GLYPH_DB_PATH` env var

When seeding or resetting the DB, restart dart_server (it holds a file handle).

### 4. SVG Icons — Source-Level Tinting (Permanent Fix)

**Do NOT use `ColorFilter` for icon tinting.** It operates on the rasterized
image and causes solid-square artifacts with stroke-based SVGs (anti-aliased
edge pixels get flooded with solid color by `BlendMode.srcIn`/`srcATop`).

**The permanent fix** (in `flutter_ui/lib/src/widgets/app_icon.dart`):
1. Load SVG file as a string via `DefaultAssetBundle.loadString()`
2. Replace `#FFFFFF` with the target color hex in the SVG **source**
3. Render with `SvgPicture.string()` — native rendering, correct anti-aliasing

All SVG files in `shared/icons/` MUST use explicit `#FFFFFF` for stroke/fill
on **each path element** (flutter_svg does NOT inherit from root `<svg>`).

When adding a new icon:
1. Create the SVG in `shared/icons/` with `fill="none"` + `stroke="#FFFFFF"`
   on each `<path>` (or `fill="#FFFFFF"` on each `<circle>` for fill icons)
2. Copy to `react_ui/public/icons/` and `flutter_ui/assets/icons/`
3. Add inline SVG component to `react_ui/src/components/icons.jsx`
4. Add enum case to `AppIconName` in `flutter_ui/lib/src/widgets/app_icon.dart`
5. Flutter needs a FULL RESTART (not hot restart) to pick up asset changes

### 5. OLED Black Theme + JetBrains Mono

- Background: `#000000` (pure black)
- Surface: zinc-900 `#18181B`, zinc-800 `#27272A`
- Text: white `#FFFFFF`, zinc-400 `#A1A1AA`, zinc-500 `#71717A`
- Accent: blue-500 `#3B82F6`, blue-600 `#2563EB`
- Success: emerald-500 `#10B981`, emerald-600 `#059669`
- Error: red-500 `#EF4444`, red-600 `#DC2626`
- Font: JetBrains Mono everywhere (Google Fonts in Flutter, CSS import in React)
- Max width: 768px (`max-w-3xl`) centered container

Color tokens are defined in:
- React: Tailwind classes (zinc-*, blue-*, etc.)
- Flutter: `AppColors` in `lib/src/theme.dart`

### 6. Flutter: Material 3 Components, Custom Styling

Use M3 components (FilledButton, IconButton, TextField, etc.) for behavior
(ripple, focus, accessibility) but override visuals via the central theme
in `lib/src/theme.dart` (`buildAppTheme()`). Do NOT style components
individually — add/override in the theme.

### 7. FSRS-6 Spaced Repetition

Uses the official `fsrs` Dart package (v2.0+). Key concepts:
- Each Note has FSRS state: `fsrsState`, `fsrsStep`, `fsrsStability`,
  `fsrsDifficulty`, `fsrsDue`, `fsrsLastReview`
- Ratings: Again(1), Hard(2), Good(3), Easy(4)
- Auto-rating in study: correct → Good(3), wrong → Again(1)
- New cards: `fsrsLastReview == null`
- Due cards: `fsrsDue <= now` AND `fsrsLastReview != null`
- Review logs stored in `ReviewLogs` table
- Fuzzing is DISABLED for deterministic scheduling
- **UI terminology**: FSRS state 2 (review) is displayed as **"Mature"** in the UI
  (not "Review") to avoid confusion with the act of reviewing

### 8. Markdown + LaTeX Math Support

Notes support markdown and LaTeX math:
- Inline math: `$...$`
- Block math: `$$...$$`
- Markdown: `**bold**`, `*italic*`, `` `code` ``, lists, etc.

Rendering:
- React: `MarkdownText.jsx` (react-markdown + remark-math + rehype-katex)
- Flutter: `lib/src/widgets/markdown_text.dart` (flutter_markdown + flutter_math_fork)

The `contentFormat` column on Notes defaults to `'markdown'`.

### 9. Markdown Rendering Parity Contract

React (MarkdownText.jsx) and Flutter (markdown_text.dart) are separate implementations
that must stay in sync. When changing markdown/math rendering behavior:
1. Update BOTH implementations in the same PR
2. Test with these cases: inline math $...$, block math $$...$$, **bold**, *italic*, `code`,
   mixed text+math on same line, markdown inside table cells
3. The Flutter implementation uses Text.rich + WidgetSpan for inline math flow
   (NOT Column children — that breaks inline layout)

## Build & Test Commands

```bash
# dart_engine
cd dart_engine && dart analyze && dart test
cd dart_engine && dart run build_runner build  # after schema changes

# dart_server
cd dart_server && dart analyze
cd dart_server && PORT=8899 GLYPH_DB_PATH=../data/glyph.db dart run bin/server.dart

# react_ui
cd react_ui && npm run build
cd react_ui && VITE_API_URL=http://localhost:8899 npm run dev

# flutter_ui
cd flutter_ui && flutter analyze
cd flutter_ui && flutter build linux --debug
cd flutter_ui && flutter run -d linux

# Seed database
cd dart_engine && GLYPH_DB_PATH=../data/glyph.db dart run bin/seed.dart
```

## Background Processes

Three long-running processes (managed via `tools.process`):

1. **dart_server**: `dart run bin/server.dart` on port 8899
   - Env: `PORT=8899`, `GLYPH_DB_PATH=../data/glyph.db`
2. **React**: `npm run dev` on port 5173
   - Env: `VITE_API_URL=http://localhost:8899`
3. **Flutter**: `flutter run -d linux`
   - Hot reload: write `r` to stdin
   - Hot restart: write `R` to stdin
   - Full restart needed for: asset changes, new files, pubspec changes

## Schema Version History

| Version | Changes |
|---------|---------|
| v1 | Initial Decks table |
| v2 | Added Notes table (front/back) |
| v3 | Notes → MCQ format (question, option1-4, answer, explanation, tags) |
| v4 | Added FSRS-6 columns to Notes + ReviewLogs table |
| v5 | Added `contentFormat` column (markdown/LaTeX support) |
| v6 | Added `imagePath` column (note image/media support) |

## Drift Schema Changes

After modifying tables in `dart_engine/lib/src/database/tables.dart`:
1. Bump `schemaVersion` in `database.dart`
2. Add migration logic in `migration.onUpgrade`
3. Run `dart run build_runner build` in dart_engine
4. Run `dart pub get` in dart_server and flutter_ui
5. For `dateTime()` columns in migrations: use constant defaults
   (e.g., `Constant(DateTime.fromMillisecondsSinceEpoch(0))`),
   NOT `currentDateAndTime` — SQLite ALTER TABLE rejects non-constant defaults
6. Foreign key `references()` with cascade does NOT work reliably —
   use plain `integer()` columns + manual cascade in delete methods

## Key File Locations

| What | React | Flutter |
|------|-------|---------|
| Theme/tokens | Tailwind classes | `lib/src/theme.dart` |
| Icons | `src/components/icons.jsx` | `lib/src/widgets/app_icon.dart` |
| Markdown | `src/components/MarkdownText.jsx` | `lib/src/widgets/markdown_text.dart` |
| DB provider | `src/api.js` (HTTP) | `lib/src/database_provider.dart` (embedded) |
| Study page | `src/components/StudyPage.jsx` | `lib/src/study_page.dart` |
| Deck preview | `src/components/DeckPreview.jsx` | `lib/src/deck_preview_page.dart` |
| Add note | `src/components/AddNotePage.jsx` | `lib/src/add_note_page.dart` |
| Deck table | `src/components/DeckTable.jsx` | `lib/src/widgets/deck_table.dart` |

## API Endpoints (dart_server)

```
GET    /api/decks                    # List decks with counts
POST   /api/decks                    # Create deck
GET    /api/decks/:id                # Get deck
PUT    /api/decks/:id                # Rename deck
DELETE /api/decks/:id                # Delete deck (cascades notes + reviews)
GET    /api/decks/search/:query      # Search decks

GET    /api/decks/:id/study?filter=all|new|due  # Study session (stats + next card)
POST   /api/decks/:id/study/review   # Submit review (body: noteId, selectedOption 1-4)
GET    /api/decks/:id/stats          # Detailed deck stats
GET    /api/decks/:id/review-logs    # List review logs
POST   /api/decks/:id/review-logs    # Create review log

GET    /api/decks/:id/notes          # List notes
POST   /api/decks/:id/notes          # Create note
GET    /api/decks/:id/notes/:noteId  # Get note
PUT    /api/decks/:id/notes/:noteId  # Update note
PUT    /api/decks/:id/notes/:noteId/fsrs  # Restore FSRS state (import)
DELETE /api/decks/:id/notes/:noteId  # Delete note

POST   /api/media                    # Upload image (multipart) → { path }
GET    /media/<fileName>             # Serve uploaded media
```

## Environment

- OS: Linux (Omarchy)
- Dart SDK: 3.14.3
- Flutter: 3.50.3 (custom `material_ui` package)
- Node: v26+ / npm 11+
- Only `linux` Flutter device enabled
