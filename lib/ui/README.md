# Glyph UI kit (`lib/ui/`)

The neo-brutalist component kit — shadcn/ui-style: components live in
this repo, you own the code, and Material stays underneath as the
behavior/accessibility layer.

## Contents

| File | What it is |
|---|---|
| `tokens.dart` | `AppTokens` — radii, shadow offsets, lift distances, durations, border widths — plus `hardShadow` / `hardShadowGray`. Single source of truth for every style constant. |
| `primitives/brutal_lift.dart` | `BrutalLift` — the shared lift physics: foreground translates, hard shadow holds its absolute position (`shadowOffset = baseOffset − lift`). Controlled: parents own the trigger (hover/press/focus), the primitive owns the animation and shadow geometry. |
| `components/app_button.dart` | `AppButton` — filled (primary, gray-tone shadow) or ghost (canvas + ink border); hover lift −1px, press +2px into the static shadow. Built on `BrutalLift` + a real `FilledButton` for semantics. |
| `components/app_card.dart` | `AppCard` — canvas fill, hairline outline, hard shadow, no ink splash; optional hover lift; tap stays on an `InkWell`. |
| `components/app_input.dart` | `AppInput` — real `TextField` inside the brutalist shell; focus ring is an inner overlay so the field never shifts under the cursor. |
| `components/app_badge.dart` | `AppBadge` — small bordered label square (flag initials, counts). |
| `components/app_icon_button.dart` | `AppIconButton` — 40×40 square icon button, inverts to solid ink on hover; `Semantics` + `Tooltip` included. |

## Rules

- **Colors** come from the ambient `ColorScheme` (any monochrome
  scheme works); **every geometric constant** comes from
  `AppTokens`. No hardcoded radii, shadows or hex colors in
  components or feature screens.
- **Behavior stays Material**: `TextField` editing, `InkWell` /
  `FilledButton` taps, `Semantics`, tooltips. The kit owns pixels,
  never interactions.
- **Purity**: `lib/ui/` imports nothing from `lib/features/`,
  `lib/theme/` or `glyph_core`. Domain wrappers (e.g. `FlagBadge`)
  live outside the kit and compose these components.

## Extracting as an SDK (for the next app)

1. Copy `lib/ui/` into the new package's `lib/` (it is already
   self-contained — verify with `grep -rn "import" lib/ui/` that only
   `material_ui` and relative imports appear).
2. Add the one external dependency: `material_ui` (the official
   decoupled Material library — same API as `flutter/material`).
3. Provide a monochrome `ColorScheme` (black/white roles) and the
   JetBrains Mono font in the host app's theme.
4. Done — the kit has no other expectations of its host.
