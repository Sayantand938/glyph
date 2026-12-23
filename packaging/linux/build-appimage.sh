#!/usr/bin/env bash
# Build a Linux AppImage from a Flutter Linux release bundle.
# Usage: packaging/linux/build-appimage.sh <bundle-dir> <output.appimage>
# Used locally and by the release workflow (.github/workflows/release.yml).
set -euo pipefail

BUNDLE="${1:?usage: build-appimage.sh <bundle-dir> <output.appimage>}"
OUT="${2:?output path required}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

APPDIR="$WORK/AppDir"
mkdir -p "$APPDIR"
cp -r "$BUNDLE"/* "$APPDIR"/
cp "$ROOT/packaging/linux/glyph.png" "$APPDIR/glyph.png"
cp "$ROOT/packaging/linux/glyph.desktop" "$APPDIR/glyph.desktop"
cp "$ROOT/packaging/linux/AppRun" "$APPDIR/AppRun"
chmod +x "$APPDIR/AppRun"

TOOL="$WORK/appimagetool"
curl -sL -o "$TOOL" \
  https://github.com/AppImage/appimagetool/releases/download/continuous/appimagetool-x86_64.AppImage
chmod +x "$TOOL"
"$TOOL" --appimage-extract-and-run "$APPDIR" "$OUT"
