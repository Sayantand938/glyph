# Glyph — Project AGENTS.md

Monochrome flashcards. Flutter app + pure-Dart core package.

## Decision policy

Do not ask clarifying questions. When a decision is needed, choose the
recommended option, proceed, and briefly note any assumptions.

## Architecture

```
glyph/                          # Flutter app shell
├── lib/
│   ├── main.dart               # Entry: opens Drift backend, runs GlyphApp
│   ├── app.dart                # Root widget, injects GlyphBackend
│   ├── theme/                  # GlyphColors, GlyphTheme (monochrome, JetBrains Mono)
│   ├── ui/                     # Neo-brutalist component kit (AppButton, AppCard, …)
│   │                           #   — self-contained, SDK extraction candidate
│   ├── shared/widgets/         # Cross-feature widgets (rich content, states,
│   │                           #   domain wrappers like FlagBadge)
│   └── features/
│       ├── home/               # Deck list, search, counts
│       ├── decks/              # Add deck, deck info
│       ├── notes/              # Note editor, answer picker
│       ├── study/              # Study screen, grade buttons (FSRS)
│       └── settings/           # Settings page
├── test/                       # Widget + integration tests (fake backend)
└── packages/
    └── glyph_core/             # Pure Dart backend — no Flutter imports
        ├── lib/
        │   ├── glyph_core.dart        # Public barrel: domain + application only
        │   ├── glyph_core_infra.dart  # Infra barrel: Drift opener + contract guard
        │   └── src/
        │       ├── domain/            # deck, note, card, fsrs, fuzz — pure types
        │       ├── application/       # contract (GlyphBackend), facade, validation, api_failure
        │       └── infrastructure/    # Drift database, row mappers, backend impl
        └── test/               # Unit tests (pure Dart, no Flutter)
```

## Hard rules

1. **`glyph_core` must stay pure Dart.** No `flutter` imports, no `dart:ui`, no `dart:io` in `domain/` or `application/`. Only `infrastructure/` may import Drift/`dart:io`. The barrel `glyph_core.dart` exports only domain + application; `glyph_core_infra.dart` additionally exports the Drift opener.
2. **All backend access goes through the `GlyphBackend` contract** (`application/contract.dart`). UI layers never import Drift directly (only the composition root `main.dart` wires the infra). Tests inject a `FakeGlyphBackend`. Heavy work stays behind the contract — see rule 9. The openers (`infrastructure/open_backend.dart`) wrap the raw Drift backend in `ContractGuardBackend` (`infrastructure/contract_guard.dart`), so clients only ever see results or `ApiFailure` — any raw exception becomes a 500 `ApiFailure` carrying the original in `cause`. Clients read runtime bounds (`Limits`, e.g. `answerOptionCount`) from the contract and never mirror them; the domain exposes `Note.options` so clients never enumerate option fields.
3. **Monochrome by default — but break it when the user asks.** The app is black/white/grey with no color accents, font always JetBrains Mono. **When the user explicitly asks to break from monochrome, do it** — user request overrides this rule. Standing exception: flag indicators render as filled color blocks (red/yellow/green) in `shared/widgets/flag_badge.dart`, per explicit user request.
4. **FSRS for scheduling.** Review grading uses the FSRS algorithm in `domain/fsrs.dart`. Do not hand-roll spacing intervals.

5. **UI kit first (`lib/ui/`).** Feature screens compose kit
   components — `AppButton`, `AppCard`, `AppInput`, `AppBadge`,
   `AppIconButton`, `AppClearButton`, `AppDropdown`, `AppToggle`,
   `AppSegmentedButton`, `AppTextInputDialog` — for styled interactive
   surfaces; never raw `FilledButton`/`ElevatedButton`/`OutlinedButton`/
   `Card`/`Chip`/`TextField`/`ListTile`/`DropdownButton`/
   `SegmentedButton`/`FloatingActionButton` for new ones. Structural
   Material (`Scaffold`, `AppBar`, `ListView`, `SnackBar`,
   `AlertDialog`, `Navigator`, `PopupMenuButton`) stays allowed. Style
   constants come from `lib/ui/tokens.dart` (`AppTokens`, `hardShadow`,
   `hardShadowGray`) — no hardcoded `BorderRadius`, `BoxShadow` or
   `Color(0x…)` in feature screens. `lib/ui/` itself must stay
   self-contained: no imports from `lib/features/`, `lib/theme/` or
   `glyph_core` (it is the SDK extraction candidate — see
   `lib/ui/README.md`). Domain wrappers (e.g. `FlagBadge`) live outside
   the kit and compose it. New patterns are extracted into
   `lib/ui/components/` just-in-time, before being used on a screen.

6. **Extend the SDK, never work around it.** When a kit component
   lacks a capability a feature needs (`autofocus`, `onSubmitted`,
   `prefixIcon`, `iconSize`, etc.), add the parameter to the kit
   component in `lib/ui/components/` — never drop the behavior,
   never fall back to a raw Material widget, never build a one-off
   custom wrapper in a feature directory. The kit is the SDK
   extraction candidate; every capability a feature needs belongs
   in the kit so the extracted SDK stays complete. If a pattern
   repeats across two or more features, extract it into the kit
   before using it a third time.

7. **No ink splash anywhere.** The monochrome theme has no gray for
   a ripple to tint with. Three layers of defense, all required:
   - **Root:** `ThemeData(splashFactory: NoSplash.splashFactory)` in
     `buildGlyphTheme()` — catches `PopupMenuItem`, `ListTile`,
     `DropdownMenuItem`, `FloatingActionButton`, and any future
     Material widget with an internal `InkWell`.
   - **Widget-level:** every `styleFrom()` call must pass
     `splashFactory: NoSplash.splashFactory` explicitly — widget-level
     styles merge with (and can override) theme styles.
   - **Separate themes:** any new `ThemeData` creation (e.g.
     `FlutterMaterialScope` for third-party packages) must also set
     `splashFactory: NoSplash.splashFactory` — a separate theme does
     NOT inherit from the root.
8. **Tooltips wait 2s and keep their distance.** `tooltipTheme` in
   `buildGlyphTheme()` sets `waitDuration: Duration(seconds: 2)`
   (the default is instant, which made tooltips feel stuck to their
   trigger) and `verticalOffset: 40` (default 24). Any separate
   `ThemeData` creation must mirror both — same trap as rule 7.
9. **Heavy work stays behind the contract — frontends never filter
   datasets.** Query languages, search, filtering and aggregation
   execute in the backend: the search DSL
   (`packages/glyph_core/lib/src/application/search/`) is pure Dart in
   the core, and `GlyphBackend.searchNotes(query)` parses and executes
   it there. Frontends send query strings / requests and render
   results — never fetch all rows and filter them locally (the Browse
   screen once did exactly that; it was moved behind the contract).
   Parse/validation errors cross the boundary as `ApiFailure` with
   user-displayable messages. SQL pushdown is a backend-internal
   optimization that must not change contract semantics. Light UI
   concerns over small local lists (autocomplete, a deck-name filter
   over a handful of decks) are fine.

## Commands

```sh
# Run the app
flutter run

# Analyze
flutter analyze

# Test — app widget tests
flutter test

# Test — core package unit tests
cd packages/glyph_core && dart test

# Regenerate Drift code after editing database.dart
cd packages/glyph_core && dart run build_runner build
```

## Testing with Marionette MCP (debug-only dev tooling)

Drive the running app with an agent: see the widget tree, tap, type,
screenshot, sweep text scale. Setup is app-side plus one connect call.

### Setup (once per project)

1. Add the packages, **pinned to the same version as the Marionette MCP
   server** — a mismatch fails `connect` with "Version mismatch":

   ```sh
   flutter pub add marionette_flutter:1.0.0 marionette_material:1.0.0
   ```

   `marionette_material` is required because this app imports
   `package:material_ui/material_ui.dart` — without it the agent cannot
   see or tap the app's buttons and fields.

2. Wire `lib/main.dart` — debug-gated, release builds untouched.
   Call `ensureInitialized` **before any plugin initialization**
   (glyph opens Drift / path_provider in `main`), early in `main()`:

   ```dart
   import 'package:flutter/foundation.dart' show kDebugMode;
   import 'package:marionette_flutter/marionette_flutter.dart';
   import 'package:marionette_material/marionette_material.dart';

   Future<void> main() async {
     if (kDebugMode) {
       MarionetteBinding.ensureInitialized(
         const MarionetteConfiguration().withMaterialUi(),
       );
     } else {
       WidgetsFlutterBinding.ensureInitialized();
     }
     // ... existing async setup (Drift, path_provider) ...
     runApp(kDebugMode
         ? MarionetteDeviceConfig(child: GlyphApp(...)) // enables set_device_config
         : GlyphApp(...));
   }
   ```

   Wrapping the root in `MarionetteDeviceConfig` enables the
   `set_device_config` tool (text-scale / bold / brightness sweeps).

### Checking the app

1. `flutter run -d linux --debug`. Grab the VM service URI from the
   output (`A Dart VM Service ... is available at: http://127.0.0.1:PORT/TOKEN=/`).
   If the build spinner hides the line, find the app pid and check
   `ss -tlnp | grep <pid>`.
2. `connect({uri, required_ui_libraries: ['material_ui']})` — always the
   first call; it reports whether the UI integration is configured.
3. Inspect: `get_interactive_elements` (types, text, bounds),
   `take_screenshots`.
4. Act: `tap` (by key / identifier / text / type / coordinates),
   `enter_text` (tap the field first, then `focused_element: true`).
   IconButtons with only a tooltip have no text — tap them by
   coordinates from their reported bounds.
5. Responsiveness sweep: resize the window narrow (~600px) and wide,
   screenshot each; `set_device_config({text_scale: 1.5})` then `2.0`,
   screenshot; combine narrow + 2.0× as the worst case. Watch the
   `flutter run` console for `A RenderFlex overflowed by ...` lines —
   the objective overflow signal. (`get_logs` needs a `LogCollector`
   configured in `MarionetteConfiguration`; the console works without
   one.) Reset with `set_device_config({reset: true})` when done.

### Hyprland window resizing (Wayland)

wmctrl/xdotool are X11-only. On Hyprland use the Lua API — note that
`hl.dsp.*` calls only *build* a dispatcher and must be wrapped in
`hl.dispatch(...)` to execute, and tiled windows must be floated
before an exact resize sticks:

```sh
hyprctl eval 'hl.dispatch(hl.dsp.window.float({window="address:0x..."}))'
hyprctl eval 'hl.dispatch(hl.dsp.window.resize({x=600,y=810,window="address:0x..."}))'
# window address from: hyprctl clients -j
```

### Caveats

- **Secrets leak into the element tree.** `get_interactive_elements`
  reports a TextField's real text even when `obscureText: true`
  (visually masked). Anyone with the VM service URI can read API keys
  this way — rotate keys after agent sessions that touched settings
  pages.
- The red DEBUG banner (debug builds) overlays the top-right corner
  and can cover header icons in screenshots — not a layout bug.
- The `kDebugMode` gate keeps release binaries free of the binding.

## Conventions

- **Always leave code properly refactored.** No leftover TODOs, dead code, or temporary hacks. Extract duplicated logic, name things clearly, and keep functions small. If you touch a file, leave it cleaner than you found it.
- **Features** are self-contained under `lib/features/<name>/` with their own `widgets/` subdir. Shared widgets go in `lib/shared/widgets/`.
- **Domain types** in `glyph_core` are immutable. Use `copyWith` for updates.
- **Errors** surface as `ApiFailure` from the contract, never as raw exceptions across the backend boundary.
- **Tests**: widget tests in root `test/` use `FakeGlyphBackend` from `test/helpers/`. Core logic tests live in `packages/glyph_core/test/` and run with plain `dart test` (no Flutter).
- **Lint**: `flutter_lints` (app) and `lints` (core). `flutter analyze` must be clean before committing.
