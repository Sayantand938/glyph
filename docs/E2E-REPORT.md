# E2E Verification Report — Marionette Walkthrough

Date: 2026-12-23. App: `flutter run -d linux --debug -t tool/e2e_main.dart`,
driven with the `marionette` CLI over the VM service URI. Screenshots in
`docs/e2e/` (numbered in walkthrough order).

## Walkthrough (all steps passed)

1. **Empty home** (`01`) — "No decks yet" empty state with Create deck action.
2. **Backend refusal** (`02`) — submitting a blank deck name shows
   "Deck name is required" and keeps the dialog open.
3. **Create deck** (`03`) — "Spanish" created, snackbar confirmation,
   deck appears in the list.
4. **Add note with rich content** (`04`–`07`) — question with markdown
   bold, explanation with inline `$...$` math and italic; live Preview
   toggle renders all of it; note saves with tags.
5. **CLI interop** — a second note (CSV fence + block math) added via
   `bin/glyph.dart` against the live app database; appears in the app.
6. **Browse** (`08`–`13`) — found and fixed a stale-tab bug (see below);
   split view at wide width; note preview renders the CSV fence as a
   real table and `$$...$$` block math as a centered fraction; Edit
   opens the editor; multi-line explanation authored in the UI
   (question/explanation fields are multi-line since this pass).
7. **Study** (`14`–`17`) — prompt renders markdown; Show answer reveals
   with the card-flip transition; Pass/Fail grade through the contract;
   second card renders block math + CSV table inside the study prompt;
   session completes with "1 passed · 1 failed".
8. **Settings** (`18`–`21`) — theme switcher, tag list with note counts,
   tag rename through the row menu (spanish → español), FSRS section
   with review progress (2/10000), read-only weights, disabled
   Optimize button below the gate.

## Bugs found and fixed during E2E

1. **Stale browse tab** (`08` vs `09`): the Browse tab lives in an
   IndexedStack and loaded once at startup — notes added elsewhere
   never appeared. Fixed with a `reloadToken` bumped on tab
   re-selection (`app.dart`, `browse_screen.dart`) + regression test.
2. **Single-line note fields**: all editor fields were `maxLines: 1`,
   making CSV fences / block math impossible to author in the UI.
   Question and explanation are now multi-line (`note_text_field.dart`).
3. **Touch targets below 48dp**: icon buttons measured 40dp, dialog
   buttons 32dp. Theme now enforces ≥48dp minimums on IconButton,
   FilledButton, OutlinedButton, TextButton (`glyph_theme.dart`),
   verified by `test/responsive_audit_test.dart` at 360dp and 1200dp.

## Responsive audit

`test/responsive_audit_test.dart` pumps every screen (home, deck
detail, note editor, study, browse, settings) at exactly 360dp and
1200dp logical width. Flutter's test binding throws on any RenderFlex
overflow, so a green run is the overflow audit; touch targets are
measured explicitly (≥48dp). Live window resizing under Hyprland
0.57's new Lua dispatch API was attempted but the dispatchers did not
take effect on this build — the widget-test audit is the verification
of record, supplemented by the wide-format live screenshots above.

## Coverage notes

- Clipboard image paste is implemented (super_clipboard → MediaStore →
  `![](media/<ref>)`) but not exercised live (no clipboard image
  available in the headless walkthrough); covered by unit tests.
- FSRS optimization above the 10,000-review gate is covered by core
  tests (gate 409, training, persistence, isolate run) and a widget
  test with a lowered threshold; not exercised live (would need 10k
  reviews).

## Deck info stats grid (live check)

The expanded stats dashboard (Phase 4) was verified live after a hot
reload into the Marionette-driven app: the deck info screen renders
the monochrome stat-card grid with real database values (phase
breakdown, due/next-due, FSRS averages, 7/30-day review counts,
retention, suspension, flags) above the notes list, with the Study /
Add actions kept above the grid so they stay reachable on narrow
screens. Screenshot: `docs/e2e/deck-info-stats-grid.png`. Narrow-width
behavior is covered by `test/responsive_audit_test.dart` and
`test/deck_stats_ui_test.dart`.
