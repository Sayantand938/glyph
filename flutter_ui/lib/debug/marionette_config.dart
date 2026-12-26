// Debug-only Marionette configuration for the material_ui custom SDK.
// Imported only behind kDebugMode — never reaches release builds.
//
// material_ui (pub.dev/packages/material_ui) is a fork of Flutter's
// Material library. Its widget classes (FilledButton, TextField, etc.)
// are DIFFERENT types from package:flutter/material.dart, so Marionette's
// built-in widget detection does not recognize them. This configuration
// teaches Marionette about the material_ui widget types.

import 'package:flutter/widgets.dart';
import 'package:marionette_flutter/marionette_flutter.dart';
import 'package:material_ui/material_ui.dart' as mui;

MarionetteConfiguration buildMarionetteConfig() {
  return MarionetteConfiguration(
    isInteractiveElement: (element) {
      final w = element.widget;
      // material_ui button family — all extend mui.ButtonStyleButton
      if (w is mui.ButtonStyleButton) return true;
      if (w is mui.IconButton) return true;
      if (w is mui.TextField) return true;
      if (w is mui.InkWell) return true;
      if (w is mui.PopupMenuButton) return true;
      if (w is mui.Switch) return true;
      if (w is mui.Checkbox) return true;
      if (w is mui.Slider) return true;
      if (w is mui.DropdownButton) return true;
      if (w is mui.FloatingActionButton) return true;
      if (w is mui.Radio) return true;
      // Shared flutter/widgets types (same identity as flutter/material)
      if (w is GestureDetector) return true;
      return false;
    },
    extractText: (element) {
      final w = element.widget;
      // Text is from flutter/widgets — shared identity, but the built-in
      // extractor may not reach it through material_ui subtrees.
      if (w is Text) return w.data;
      if (w is mui.TextField) {
        return w.controller?.text ?? w.decoration?.labelText;
      }
      return null;
    },
    shouldStopTraversalAtElement: (element) {
      final w = element.widget;
      // Stop at material_ui interactive widgets (don't traverse into them)
      if (w is mui.ButtonStyleButton) return true;
      if (w is mui.IconButton) return true;
      if (w is mui.TextField) return true;
      if (w is Text) return true;
      return false;
    },
    enableSessionReports: true,
  );
}
