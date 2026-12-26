---
name: marionette-setup
description: Set up and use Marionette MCP with the Glyph Flutter app. Use when connecting to the running Flutter app for UI inspection, screenshots, widget tree analysis, tap/type/scroll automation, or hot reload via Marionette. Covers the material_ui custom SDK compatibility, the visualDensity button height gotcha, and the debug-only configuration.
---

# Marionette Setup for Glyph Flutter App

## Critical: material_ui Custom SDK Compatibility

**Glyph's Flutter app uses `package:material_ui/material_ui.dart` instead of `package:flutter/material.dart`.** This is a fork of Flutter's Material library published on pub.dev. Its widget classes (`FilledButton`, `TextField`, `ButtonStyleButton`, etc.) are **different types** from `package:flutter/material.dart`.

Marionette's built-in widget detection only recognizes `package:flutter/material.dart` types. The fix is the official **`marionette_material`** package which provides `.withMaterialUi()`.

## Architecture

```
lib/main.dart              — Entry point, gates Marionette behind kDebugMode
lib/debug/marionette_config.dart  — Debug-only config using .withMaterialUi()
```

## Setup (Already Done)

### 1. Dependencies

```yaml
# pubspec.yaml
dependencies:
  marionette_flutter: 1.0.0   # PINNED — must match marionette_mcp version
  marionette_material: ^1.0.0  # Official material_ui integration
```

**Version pinning is critical.** The MCP server (`marionette_mcp`) runs as a long-lived process. If `marionette_flutter` is a different version than `marionette_mcp`, `connect` fails with "Version mismatch". Check with `dart pub global list | grep marionette` and pin `marionette_flutter` to match.

### 2. Debug Config (`lib/debug/marionette_config.dart`)

```dart
import 'package:marionette_flutter/marionette_flutter.dart';
import 'package:marionette_material/marionette_material.dart';

MarionetteConfiguration buildMarionetteConfig() {
  return const MarionetteConfiguration(
    enableSessionReports: true,
  ).withMaterialUi();
}
```

The `.withMaterialUi()` extension (from `marionette_material`) teaches Marionette about all `material_ui` widget types — `ButtonStyleButton`, `IconButton`, `TextField`, `InkWell`, `PopupMenuButton`, `Switch`, `Checkbox`, `Slider`, `Radio`, `DropdownButton`, `FloatingActionButton`, etc.

### 3. Entry Point (`lib/main.dart`)

```dart
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:marionette_flutter/marionette_flutter.dart';
import 'debug/marionette_config.dart' as debug_config;

void main() {
  if (kDebugMode) {
    MarionetteBinding.ensureInitialized(debug_config.buildMarionetteConfig());
  } else {
    WidgetsFlutterBinding.ensureInitialized();
  }
  runApp(const GlyphApp());
}
```

## Usage

### Connect to the running app

1. Start the app: `flutter run -d linux --debug` (from `flutter_ui/`)
2. Read the VM service URI from the output: `http://127.0.0.1:PORT/TOKEN=/`
3. Connect via MCP: `tools.mcp_marionette.connect({ uri: '...', required_ui_libraries: ['material_ui'] })`

### Key tools

| Tool | Purpose |
|---|---|
| `connect` | Attach to running app via VM service URI |
| `get_interactive_elements` | List all tappable/typeable widgets with bounds |
| `take_screenshots` | Capture the current screen (inline base64) |
| `tap` | Tap by key, text, type, or coordinates |
| `enter_text` | Type into a text field |
| `hot_reload` | Hot reload (widget changes only) |
| `hot_restart` | Hot restart (re-executes main()) |
| `get_logs` | Read app logs |

### Important: Hot Restart vs Hot Reload

- **Hot reload** (`r`): Picks up widget/build method changes. Does NOT re-execute `main()`.
- **Hot restart** (`R`): Re-executes `main()`. **Required** after changing `main.dart` or `marionette_config.dart`.
- **Full stop + start**: Required after adding new dependencies, changing `pubspec.yaml`, or adding new files. First build after a dependency change can take 3-5 minutes with the custom SDK.

## Troubleshooting

### "No isolate found with ext.flutter.marionette.getLogs extension"

The app was not started with `MarionetteBinding.ensureInitialized()`. Check:
1. `main.dart` calls `MarionetteBinding.ensureInitialized()` behind `kDebugMode`
2. The app was fully restarted (not just hot-reloaded) after the change
3. Running in debug mode (not release)

### "Version mismatch: marionette_mcp is X but marionette_flutter binding is Y"

The MCP server process was started at session begin and won't pick up updates. Either:
1. Pin `marionette_flutter` to match the running MCP version: `flutter pub add marionette_flutter:X`
2. Or restart the session so the MCP server picks up the new version

Check versions: `dart pub global list | grep marionette` and `grep marionette flutter_ui/pubspec.yaml`

### "Connection refused" when connecting

The VM service URI is stale — the app crashed or was restarted. Read the current URI from the `flutter run` process output.

### `get_interactive_elements` returns empty/sparse tree

1. The `marionette_material` package is not added or `.withMaterialUi()` is not called
2. The app was hot-reloaded instead of hot-restarted after config changes
3. A new custom widget type was added that isn't covered by `marionette_material`

### "UI integrations: missing material_ui" warning on connect

The `required_ui_libraries: ['material_ui']` parameter was passed to `connect` but the app doesn't use `.withMaterialUi()`. Add `marionette_material` and call `.withMaterialUi()` on the configuration.

### App crashes with "Asset 'packages/material_ui/shaders/ink_sparkle.frag' not found"

A known issue with the custom `material_ui` SDK on Linux. The app may crash on startup or hot restart. Fix: stop and restart the app fresh.

### Button heights are shorter than expected (40px instead of 48px)

**Root cause:** `VisualDensity.compact` is the default on desktop. Its `baseSizeAdjustment` is `Offset(-8, -8)`, which reduces the effective `minimumSize` from 48 to 40.

**Fix:** Set `visualDensity: VisualDensity.standard` in `ThemeData` (global) and on any button styles that use `FilledButton.styleFrom` (which creates a fresh style). See `lib/src/theme.dart`.

### Build takes 3-5 minutes

Normal for the first build after a dependency change with the custom `material_ui` SDK. The `frontend_server_aot` process will show high CPU usage. Subsequent hot reloads are fast (~1s).

## Do NOT

- Do NOT import `package:flutter/material.dart` in the app — it conflicts with `material_ui` types
- Do NOT call `MarionetteBinding.ensureInitialized()` without `kDebugMode` gating — it breaks release builds
- Do NOT hot-reload after changing `main.dart` — use hot restart (`R`) or full restart
- Do NOT add `marionette_flutter` to `dev_dependencies` — it must be a regular dependency
- Do NOT use `flutter pub add marionette_flutter` without pinning — it grabs the latest which may not match the running MCP server
- Do NOT hand-roll `MarionetteConfiguration` for material_ui widgets — use the official `marionette_material` package's `.withMaterialUi()`
