# Changelog

All notable changes to Glyph are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [1.0.0] - 2026-12-23

First public release.

### Added
- Decks, notes (MCQ with rich content: Markdown, KaTeX math, CSV, media),
  and tags with merge/rename/delete
- Study sessions with FSRS-7 scheduling: press an option or keys `1`–`4`
  to submit an answer, instant feedback, explanation reveal, `Enter` to
  advance
- Browse with a search DSL (free text, `tag:`/`deck:`/`flag:`/`is:`
  filters, AND/OR/NOT, parentheses) executed behind the backend contract
- Card flags, suspend, and leech handling
- Per-deck statistics and an FSRS weight optimizer trained on review
  history
- Full library export/backup
- Linux AppImage and signed ARM64 Android APK releases, built by
  GitHub Actions on version tags

[1.0.0]: https://github.com/Sayantand938/glyph/releases/tag/v1.0.0
