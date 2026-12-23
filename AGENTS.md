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
        │   ├── glyph_core_infra.dart  # Infra barrel: adds Drift opener
        │   └── src/
        │       ├── domain/            # deck, note, card, fsrs, fuzz — pure types
        │       ├── application/       # contract (GlyphBackend), facade, validation, api_failure
        │       └── infrastructure/    # Drift database, row mappers, backend impl
        └── test/               # Unit tests (pure Dart, no Flutter)
```

## Hard rules

1. **`glyph_core` must stay pure Dart.** No `flutter` imports, no `dart:ui`, no `dart:io` in `domain/` or `application/`. Only `infrastructure/` may import Drift/`dart:io`. The barrel `glyph_core.dart` exports only domain + application; `glyph_core_infra.dart` additionally exports the Drift opener.
2. **All backend access goes through the `GlyphBackend` contract** (`application/contract.dart`). UI layers never import Drift directly. Tests inject a `FakeGlyphBackend`.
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

## Testing with Marionette MCP

Use **Marionette MCP** to inspect the running app and test it interactively — navigate screens, tap widgets, verify UI behavior, and capture screenshots. Launch the app with `flutter run` first, then connect via Marionette to drive and validate the UI.

## Conventions

- **Always leave code properly refactored.** No leftover TODOs, dead code, or temporary hacks. Extract duplicated logic, name things clearly, and keep functions small. If you touch a file, leave it cleaner than you found it.
- **Features** are self-contained under `lib/features/<name>/` with their own `widgets/` subdir. Shared widgets go in `lib/shared/widgets/`.
- **Domain types** in `glyph_core` are immutable. Use `copyWith` for updates.
- **Errors** surface as `ApiFailure` from the contract, never as raw exceptions across the backend boundary.
- **Tests**: widget tests in root `test/` use `FakeGlyphBackend` from `test/helpers/`. Core logic tests live in `packages/glyph_core/test/` and run with plain `dart test` (no Flutter).
- **Lint**: `flutter_lints` (app) and `lints` (core). `flutter analyze` must be clean before committing.
