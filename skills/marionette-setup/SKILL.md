---
name: marionette-setup
description: Set up and use Marionette MCP with the Glyph Flutter app. Use when connecting to the running Flutter app for UI inspection, screenshots, widget tree analysis, tap/type/scroll automation, or hot reload via Marionette. Covers the material_ui custom SDK compatibility issue and the debug-only configuration.
---

# Marionette Setup for Glyph Flutter App

## Critical: material_ui Custom SDK Compatibility

**Glyph's Flutter app uses `package:material_ui/material_ui.dart` instead of `package:flutter/material.dart`.** This is a fork of Flutter's Material library published on pub.dev. Its widget classes (`FilledButton`, `TextField`, `ButtonStyleButton`, etc.) are **different types** from `package:flutter/material.dart`.

Marionette's built-in widget detection only recognizes `package:flutter/material.dart` types. Without custom configuration, `get_interactive_elements` returns an empty/sparse tree and `tap` cannot find buttons.

## Architecture

```
lib/main.dart              — Entry point, gates Marionette behind kDebugMode
lib/debug/marionette_config.dart  — Debug-only MarionetteConfiguration for material_ui
```

## Setup (Already Done)

### 1. Dependency

```yaml
# pubspec.yaml
dependencies:
  marionette_flutter: ^0.7.0
```

### 2. Debug Config (`lib/debug/marionette_config.dart`)

Teaches Marionette about `material_ui` widget types via `isInteractiveElement`, `extractText`, and `shouldStopTraversalAtElement`. Key mappings:

| material_ui type | Marionette role |
|---|---|
| `mui.ButtonStyleButton` (base of FilledButton/TextButton/OutlinedButton) | interactive + stop traversal |
| `mui.IconButton` | interactive + stop traversal |
| `mui.TextField` | interactive + stop traversal + text extraction |
| `mui.InkWell` | interactive |
| `mui.PopupMenuButton` | interactive |
| `mui.Switch`, `mui.Checkbox`, `mui.Slider`, `mui.Radio`, `mui.DropdownButton`, `mui.FloatingActionButton` | interactive |
| `Text` (from flutter/widgets — shared identity) | text extraction + stop traversal |
| `GestureDetector` (from flutter/widgets — shared identity) | interactive |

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
3. Connect via MCP: `tools.mcp_marionette.connect({ uri: '...' })`

### Key tools

| Tool | Purpose |
|---|---|
| `connect` | Attach to running app via VM service URI |
| `get_interactive_elements` | List all tappable/typeable widgets |
| `take_screenshots` | Capture the current screen |
| `tap` | Tap a widget by key, text, or coordinates |
| `enter_text` | Type into a text field |
| `hot_reload` | Hot reload the app |
| `hot_restart` | Hot restart (needed after main.dart changes) |
| `get_logs` | Read app logs |

### Important: Hot Restart vs Hot Reload

- **Hot reload** (`r`): Picks up widget/build method changes. Does NOT re-execute `main()`.
- **Hot restart** (`R`): Re-executes `main()`. **Required** after changing `main.dart` or `marionette_config.dart`.
- **Full stop + start**: Required after adding new dependencies, changing `pubspec.yaml`, or adding new files.

## Troubleshooting

### "No isolate found with ext.flutter.marionette.getLogs extension"

The app was not started with `MarionetteBinding.ensureInitialized()`. Check:
1. `main.dart` calls `MarionetteBinding.ensureInitialized()` behind `kDebugMode`
2. The app was fully restarted (not just hot-reloaded) after the change
3. Running in debug mode (not release)

### "Connection refused" when connecting

The VM service URI is stale — the app crashed or was restarted. Read the current URI from the `flutter run` process output.

### `get_interactive_elements` returns empty/sparse tree

The `MarionetteConfiguration` is not recognizing the app's widgets. This happens when:
1. Using `material_ui` without the custom config in `lib/debug/marionette_config.dart`
2. A new custom widget type was added that isn't in the config — add it to `isInteractiveElement`

### App crashes with "Asset 'packages/material_ui/shaders/ink_sparkle.frag' not found"

A known issue with the custom `material_ui` SDK on Linux. The app may crash on startup or hot restart. Fix: stop and restart the app fresh. If persistent, check that the `material_ui` package version in `pubspec.yaml` matches the SDK.

### Version mismatch between marionette_mcp and marionette_flutter

Upgrade both together: `flutter pub add marionette_flutter` and `dart pub global activate marionette_mcp`.

## Do NOT

- Do NOT import `package:flutter/material.dart` in the app — it conflicts with `material_ui` types
- Do NOT call `MarionetteBinding.ensureInitialized()` without `kDebugMode` gating — it breaks release builds
- Do NOT hot-reload after changing `main.dart` — use hot restart (`R`) or full restart
- Do NOT add `marionette_flutter` to `dev_dependencies` — it must be a regular dependency (the binding is imported in `main.dart`)
