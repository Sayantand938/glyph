# Glyph — Project Specification

> **Glyph** is a monochrome flashcards application built with Flutter (desktop/mobile)
> and a pure-Dart core package. It uses the FSRS spaced-repetition algorithm for
> scheduling, Drift/SQLite for persistence, and supports rich note content including
> Markdown, LaTeX math, CSV tables, and clipboard-pasted images.

---

## 1. Overview

| Attribute | Value |
|-----------|-------|
| **Name** | Glyph |
| **Tagline** | Monochrome flashcards |
| **Version** | 1.0.0+1 |
| **Platforms** | Linux, Android, Web (Flutter) |
| **Core language** | Dart (pure, no Flutter in `glyph_core`) |
| **UI framework** | Flutter + `material_ui` |
| **Database** | SQLite via Drift ORM |
| **Scheduling** | FSRS (Free Spaced Repetition Scheduler) |
| **Font** | JetBrains Mono (400/600/700/800) |
| **Theme** | Strictly monochrome — black, white, grey only |

---

## 2. Architecture

### 2.1 High-Level Structure

```
glyph/                               # Flutter app shell
├── lib/
│   ├── main.dart                    # Entry: opens Drift backend, runs GlyphApp
│   ├── app.dart                     # Root widget, injects GlyphBackend, bootstrap
│   ├── theme/                       # GlyphColors, GlyphTheme (monochrome)
│   ├── shared/
│   │   ├── media/                   # MediaStore, MediaScope (image storage)
│   │   └── widgets/                 # RichContent, EmptyState, ErrorState,
│   │                                #   ErrorBoundary, FlagBadge, CsvTable,
│   │                                #   NoteRow, GridBackground, FlutterMaterialScope
│   └── features/
│       ├── home/                    # Deck list, search, counts, add deck
│       ├── browse/                  # Search, notes list, preview, edit
│       ├── decks/                   # Add deck, deck info screen
│       ├── notes/                   # Note editor (add/edit), answer picker
│       ├── study/                   # Study screen, grade buttons (FSRS)
│       └── settings/                # Settings, FSRS params, tag management
├── test/                            # Widget tests (FakeGlyphBackend)
├── tool/                            # E2E driver (Marionette bridge)
└── packages/
    └── glyph_core/                  # Pure Dart backend — zero Flutter imports
        ├── bin/glyph.dart           # Headless CLI entrypoint
        ├── lib/
        │   ├── glyph_core.dart      # Public barrel: domain + application only
        │   ├── glyph_core_infra.dart# Infra barrel: adds Drift opener
        │   └── src/
        │       ├── domain/          # deck, note, card, fsrs, fsrs_optimizer,
        │       │                    #   fuzz, note_search — pure immutable types
        │       ├── application/     # contract (GlyphBackend), facade,
        │       │                    #   validation, api_failure
        │       └── infrastructure/  # Drift database, row mappers, backend impl,
        │                            #   deck stats, open_backend
        └── test/                    # Unit tests (pure Dart, `dart test`)
```

### 2.2 Layer Rules (Hard Constraints)

1. **`glyph_core` is pure Dart.** No `flutter`, `dart:ui`, or `dart:io` imports
   in `domain/` or `application/`. Only `infrastructure/` may import Drift/`dart:io`.
2. **Two barrels**: `glyph_core.dart` exports domain + application (safe for any
   client). `glyph_core_infra.dart` additionally exports the Drift opener.
3. **All backend access via `GlyphBackend` contract** (`application/contract.dart`).
   UI layers never import Drift directly. Tests inject `FakeGlyphBackend`.
4. **Errors surface as `ApiFailure`** — never raw exceptions across the boundary.
5. **Domain types are immutable** with `copyWith` for updates.

### 2.3 Database Schema (Drift, v6)

| Table | Purpose |
|-------|---------|
| `Decks` | id, name, created_at |
| `Notes` | id, deck_id, question, option1–4, answer (1–4), explanation |
| `Cards` | id, note_id, FSRS state (stability, difficulty, due, etc.), `suspended`, `flag` |
| `Tags` | id, name (unique) |
| `NoteTags` | note_id, tag_id (join table) |
| `ReviewLog` | card_id, rating, reviewed_at (for FSRS optimization) |
| `AppSettings` | key-value store (FSRS weights, last optimization result) |

---

## 3. Features

### 3.1 Implemented ✅

#### Decks & Home
- Deck list with total/new/due counts per deck
- Deck search bar (fuzzy filter)
- Add deck dialog
- Empty state when no decks exist

#### Notes
- Note editor with 4-option multiple choice format (answer 1–4)
- Markdown support in question, options, and explanation fields
- Live preview in editor
- Tag input with autocomplete from existing tags
- Edit existing notes (FSRS schedule preserved on edit)

#### Rich Content (rendered in study, browse, preview)
- **Markdown** via `flutter_markdown_plus` (HTML sanitized)
- **Math equations**: inline `$...$` and block `$$...$$` via `flutter_math_fork`
- **CSV tables**: ` ```csv ` fenced blocks parsed (RFC-4180 subset) and rendered as `Table`
- **Images**: paste from clipboard (`super_clipboard`), saved to
  `<app_support>/media/<uuid>.<ext>`, referenced as `![](media/<ref>)` in the field.
  Image bytes never stored in the database. Orphaned media cleaned at startup.

#### Study
- Due card queue per deck
- Card flip animation (question → answer)
- FSRS grading: Again / Good (extendable to full 4-button scale)
- Suspend/unsuspend toggle from study header
- "All caught up" empty state with next due date
- Suspended cards excluded from queue; review refused with 409

#### Browse
- Token-based fuzzy search across note fields, deck names, tags (300ms debounce)
- Filter by tag (dropdown)
- Filter by flag color (dropdown)
- Notes list with question snippet, deck name, tags, flag badge, suspended strikethrough
- Note preview pane (full rendered content, correct option marked)
- Edit button → note editor in edit mode
- Suspend/unsuspend from row menu
- Flag picker from row menu (red/green/blue/yellow/none)
- Bulk select mode for bulk suspend/unsuspend
- Responsive: list-only below 840dp (tap → full-screen preview),
  list+preview split at ≥840dp

#### Flags
- Four colors only: `red`, `green`, `blue`, `yellow` (+ `none`)
- Displayed as monochrome letter badges (R/G/B/Y) — resolves flags-vs-monochrome
  rule by letter, never hue
- Filterable in browse

#### Tags
- Normalized schema: `Tags` + `NoteTags` join table (schema v6)
- Migrated from legacy comma-separated strings
- Autocomplete input in note editor
- Filter by tag in browse
- Tag management in settings (rename, merge, delete unused)

#### Suspended Cards
- `suspended` boolean on cards (schema v6)
- Toggle from study screen and browse row menu
- Excluded from due queries and study queue
- Visual strikethrough in browse
- Bulk suspend/unsuspend from browse select mode

#### FSRS Optimization
- Review history collected per review in `ReviewLog`
- Gate: optimization refused (409) below **10,000 total reviews**
- Progress toward threshold shown in settings
- Background isolate optimization (`Isolate.run`) with pure-Dart Adam optimizer
  + finite-difference gradients (`domain/fsrs_optimizer.dart`)
- Optimized weights stored in AppSettings, loaded into scheduler
- Current FSRS parameters displayed read-only in settings
- "Optimize now" button (disabled until threshold met)
- Last run logged: loss before/after, iterations, review count

#### Empty States & Error Handling
- `EmptyState` widget used across home, deck info, study, browse, settings
- `ErrorState` widget for `ApiFailure` with retry action
- `ErrorBoundary` as generic fallback (`ErrorWidget.builder`)
- Database open failure → retry screen (`GlyphBootstrapApp`)
- Image load failure → placeholder with retry (`MediaImage`)

#### Headless CLI
- Binary: `packages/glyph_core/bin/glyph.dart`
- Same `GlyphBackend` contract, same SQLite file as the app
- Commands: decks list/create, notes list/add, study list, review pass/fail,
  browse (text/tag/flag), tags, stats, export JSON
- Exit codes: 0 (success), 1 (usage error), 2 (backend refusal)
- Documented in `CLI.md`
- E2E tested via `packages/glyph_core/test/cli_test.dart`

### 3.2 Pending / In Progress 🔄

| Item | Status |
|------|--------|
| Screen completeness audit (Phase 4) | Not started |
| Mobile responsiveness audit (~360px / ~1200px) | Not started |
| Marionette E2E verification walkthrough (Phase 5) | Not started |
| Flag picker on study screen | Noted as future polish |
| UI/UX visual polish pass | Blocked until E2E verified |

---

## 4. Design System

### 4.1 Visual Constraints
- **Monochrome only**: black, white, grey. Zero color accents.
- **Font**: JetBrains Mono exclusively (weights 400/600/700/800)
- **Flags**: represented as letter badges (R/G/B/Y), never as colored hues
- **Background**: subtle SVG grid pattern (`assets/grid.svg`)

### 4.2 Responsive Behavior
- Browse: single-pane list below 840dp, split list+preview at ≥840dp
- Touch targets: minimum 48px (audit pending)

---

## 5. Testing Strategy

| Layer | Tool | Location |
|-------|------|----------|
| Core unit tests | `dart test` | `packages/glyph_core/test/` |
| Widget tests | `flutter test` | `test/` (uses `FakeGlyphBackend`) |
| CLI E2E | subprocess | `packages/glyph_core/test/cli_test.dart` |
| UI E2E | Marionette MCP | `tool/e2e_main.dart` (dev-only bridge) |
| Lint | `flutter analyze` | Must be clean before commit |

---

## 6. Key Dependencies

### App (`pubspec.yaml`)
| Package | Purpose |
|---------|---------|
| `material_ui` | UI component library |
| `glyph_core` | Backend (path dependency) |
| `flutter_markdown_plus` | Markdown rendering |
| `flutter_math_fork` | LaTeX math rendering |
| `super_clipboard` | Clipboard image paste |
| `flutter_svg` | SVG asset rendering |
| `path_provider` | App support directory |
| `uuid` | Media file naming |
| `marionette_flutter` | E2E driver (dev-only) |

### Core (`packages/glyph_core/pubspec.yaml`)
| Package | Purpose |
|---------|---------|
| `drift` | SQLite ORM |
| `args` | CLI argument parsing |
| `sqlite3` | SQLite bindings (dev) |
| `build_runner` / `drift_dev` | Code generation (dev) |

---

## 7. Commands Reference

```sh
# Run the app
flutter run -d linux

# Analyze
flutter analyze

# Test — app widget tests
flutter test

# Test — core unit tests
cd packages/glyph_core && dart test

# Regenerate Drift code after schema changes
cd packages/glyph_core && dart run build_runner build

# Headless CLI
cd packages/glyph_core && dart run bin/glyph.dart <command>
```

---

## 8. Document Map

| File | Purpose |
|------|---------|
| `SPEC.md` | This file — consolidated project specification |
| `AGENTS.md` | Agent behavior rules, architecture constraints, conventions |
| `tasks.md` | Phase-by-phase implementation task breakdown with status |
| `CLI.md` | Headless CLI command reference |
