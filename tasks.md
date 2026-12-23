# Glyph — Tasks

## Phase 1 — Foundation: Empty States & Error Screens

Shared widgets: `lib/shared/widgets/empty_state.dart`,
`lib/shared/widgets/error_state.dart`,
`lib/shared/widgets/error_boundary.dart`.

- [x] Design and implement empty states for every screen that can have zero content:
  - [x] Home: no decks yet → prompt to create first deck (EmptyState + "Create deck" action)
  - [x] Deck info: no notes in deck → prompt to add first note (notes list + EmptyState)
  - [x] Study: no cards due → "all caught up" state with next due date (`nextDueAt` on `StudyList`)
  - [x] Browse: no notes match search → clear "no results" message
  - [x] Settings: sensible defaults shown when no data exists
- [x] Design and implement error screens for failure modes:
  - [x] Database open failure → retry screen (`GlyphBootstrapApp` in `lib/app.dart`)
  - [x] Backend contract `ApiFailure` → user-friendly error with retry (ErrorState on home, study, deck info, browse)
  - [x] Network/IO errors during image load → placeholder with retry (`MediaImage` in `rich_content.dart`)
  - [x] Generic fallback error boundary widget (`ErrorWidget.builder` → `GlyphErrorBoundary` in `main.dart`)

## Phase 2 — Browse Screen

- [x] Create `lib/features/browse/` with:
  - [x] Search bar (token-based fuzzy search across note fields, deck names, tags — `searchNotes` contract + `domain/note_search.dart`, 300ms debounce)
  - [x] Notes list (scrollable, shows question snippet, deck name, tags — shared `NoteRow`)
  - [x] Note preview pane (full content, correct option marked, explanation, tags)
  - [x] Edit button on preview → note editor in edit mode (`updateNote` contract; card FSRS schedule untouched)
- [x] Wire browse into app navigation (bottom `NavigationBar`: Decks / Browse, `IndexedStack`)
- [x] Empty state: no notes at all / no search results
- [x] Responsive: list-only below 840dp (tap pushes `NotePreviewScreen`), list+preview split at ≥840dp

## Phase 3 — Rich Note Content

- [x] **Markdown support** in note fields (front and back):
  - Uses `flutter_markdown_plus` (HTML sanitized by the markdown builder, no raw HTML injection)
  - Rendered via shared `RichContent` in study, browse preview, and editor live preview
- [x] **Clipboard image paste**:
  - Ctrl/Cmd+V in the note editor detects image data via `super_clipboard`
  - Saved to `<app_support>/media/<uuid>.<ext>` via `MediaStore`; only `![](media/<ref>)` stored in the field
  - Never stores image bytes in the database
  - Rendered in preview and study screens from the media folder (`MediaImage`)
  - Orphaned media cleaned up at startup (`GlyphBootstrapApp`)
- [x] **Math equations**:
  - Inline `$...$` and block `$$...$$` via `flutter_math_fork` (wrapped in `FlutterMaterialScope` for the material_ui split)
  - Rendered in preview, study, and browse through `RichContent`
- [x] **CSV codeblocks as tables**:
  - ` ```csv ` fenced blocks parsed by `parseCsv` (RFC-4180 subset) and rendered as a `Table` widget
  - First row = header; malformed CSV falls back to raw text

## Phase 4 — Screen Completeness & Responsive Audit

- [x] Verify each screen is functionally complete:
  - [x] Home — deck list, search, counts, add deck
  - [x] Deck info — stats, note list, study button, deck settings
  - [x] Study — prompt, grade buttons (FSRS), card flip animation
  - [x] Browse — search, list, preview, edit (from Phase 2)
  - [x] Add/Edit note — markdown editor with live preview, tag input, image paste
  - [x] Settings — all toggles functional, FSRS params visible
- [x] **Deck info: expanded stats widgets**:
  - [x] Add a stats dashboard section to `deck_info_screen.dart` with widgets for:
    - Total notes / total cards in deck
    - New / learning / review / relearning card counts (FSRS state breakdown)
    - Due today count + next due date
    - Average ease / stability / difficulty across cards
    - Reviews in last 7/30 days (from `ReviewLog`)
    - Retention rate (pass vs fail ratio)
    - Suspended card count
    - Flag distribution (count per flag color)
  - [x] Extend `DeckStats` in `glyph_core` (`infrastructure/deck_stats.dart`) to compute these aggregates
  - [x] Expose via `GlyphBackend` contract as `getDeckStats(deckId)`
  - [x] Render as a grid of monochrome stat cards at the top of deck info, above the notes list
  - Note: FSRS has no SM-2 ease factor — "avg ease" is served as average current retrievability (recall probability, `avgRetrievability`), rendered as "Avg recall". Phase classification is derived (documented in `classifyCardPhase`) since cards store no explicit state enum; action buttons sit above the grid so the primary action stays reachable on narrow screens.
- [x] **Mobile responsiveness audit**:
  - Test on narrow viewport (~360px) and wide (~1200px)
  - Fix overflow, unreachable buttons, cramped layouts
  - Ensure touch targets are ≥48px
  - Verify text doesn't clip or overlap
  - Verified by `test/responsive_audit_test.dart` (every screen pumped at 360dp + 1200dp; overflow throws, touch targets measured) — live Hyprland window resize was unreliable, so the widget-test audit is the verification of record (see `docs/E2E-REPORT.md`)

## Phase 5 — E2E Verification & Headless CLI

- [x] **Marionette MCP end-to-end testing**:
  - [x] App launched with the Marionette bridge (`tool/e2e_main.dart`), driven via the marionette CLI
  - [x] Walkthrough: create deck → add note (markdown, math, csv) → study → grade → browse → search → edit note → settings → tag rename
  - [x] Screenshots captured at each step in `docs/e2e/`; report in `docs/E2E-REPORT.md`
  - [x] Three real bugs found and fixed during the walkthrough (stale browse tab, single-line editor fields, sub-48dp touch targets)
- [x] **Headless CLI usability**:
  - Core operations work without UI: `packages/glyph_core/bin/glyph.dart` — create deck, add note, list due, review card, browse, tags, stats, JSON export (all via the `GlyphBackend` contract, incl. new `exportData`)
  - Documented in `CLI.md` (repo root) and `--help`-style usage text; exit codes 0/1/2
  - Covered by `packages/glyph_core/test/cli_test.dart` (subprocess E2E)
- [x] All Phase 1–4 checkboxes verified via Marionette before marking done (see `docs/E2E-REPORT.md`; image paste and the 10k-review optimization gate are covered by automated tests rather than the live walkthrough — noted in the report)

## Phase 6 — Data Model: Tags, Suspended Cards, Flags

- [x] **Normalize tags**:
  - `Tags` + `NoteTags` tables in Drift schema v6; comma-separated column dropped, reads reconstruct the string
  - Migration rebuilds normalized rows from existing tag strings
  - Tag input widget: `RawAutocomplete` over existing tags in the note editor, create-on-the-fly
  - Filter by tag in browse screen (dropdown)
  - Tag management in settings (rename, merge, delete unused)
- [x] **Suspended cards**:
  - `suspended` boolean on cards (schema v6, default false)
  - Toggle suspend/unsuspend from study screen (header button) and browse (row menu)
  - Suspended cards excluded from due queries and study queue; review refused with 409
  - Shown visually as strikethrough in browse rows
  - Bulk suspend/unsuspend from browse Select mode
- [x] **Flags**:
  - `flag` enum on cards: `none`, `red`, `green`, `blue`, `yellow` (schema v6)
  - Flag picker in browse row menu (study screen suspend only — flag picker on study noted as future polish)
  - Filter by flag in browse (dropdown)
  - Shown as a monochrome letter badge (R/G/B/Y) on list items — resolves the flags-vs-monochrome rule by letter, never hue
  - Only these 4 colors + none — no custom colors

## Phase 7 — FSRS Optimization

- [x] **FSRS parameter optimization**:
  - Review history collected per review in `ReviewLog` (schema v6)
  - Gate: optimization refused (409) below 10,000 total reviews (`fsrsOptimizationMinReviews`, served via `Limits`)
  - Review count progress toward the threshold shown in settings
  - Optimization runs in a background isolate (`Isolate.run` in the Drift backend); pure-Dart Adam optimizer with finite-difference gradients in `domain/fsrs_optimizer.dart`
  - Optimized weights stored in AppSettings (`fsrs_weights`) and loaded into the scheduler for all future reviews
  - Current FSRS parameters displayed in settings (read-only)
  - "Optimize now" button in settings, disabled until the threshold is met
  - Last run logged (`fsrs_last_result`) and displayed: loss before/after, iterations, review count

---

## Post-Verification

After all phases are verified via Marionette E2E, the UI/UX polish pass begins.
Do not start visual polish until functional completeness is confirmed.
