// Debug-only Marionette configuration for the material_ui custom SDK.
// Imported only behind kDebugMode — never reaches release builds.
//
// Uses the official marionette_material package which provides
// .withMaterialUi() — the correct way to teach Marionette about
// material_ui widget types (a fork of flutter/material with different
// type identities).

import 'package:marionette_flutter/marionette_flutter.dart';
import 'package:marionette_material/marionette_material.dart';

MarionetteConfiguration buildMarionetteConfig() {
  return const MarionetteConfiguration(
    enableSessionReports: true,
  ).withMaterialUi();
}
