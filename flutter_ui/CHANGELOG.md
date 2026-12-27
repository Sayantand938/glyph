# Changelog

## 1.0.2

- **Fix Android database path**: use `getApplicationDocumentsDirectory()` on mobile instead of hardcoded `/home/...` path
- **Fix JetBrains Mono font**: bundle TTF files as assets instead of runtime `google_fonts` download
- Add `path_provider` dependency
- Remove `google_fonts` dependency
- Make `MediaHelper.mediaDir` and `resolveMediaPath` async
- Update `NoteImage` to use `FutureBuilder` for async path resolution

## 1.0.0

- Initial version.
