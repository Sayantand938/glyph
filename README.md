# Glyph

Monochrome flashcards. A neo-brutalist, keyboard-driven spaced-repetition
app — Flutter front end, pure-Dart core, FSRS-7 scheduling.

![license](https://img.shields.io/badge/license-MIT-black)

## Features

- **Decks & notes** — multiple-choice notes (question, 4 options, answer,
  explanation, tags) with rich content: Markdown, inline/block KaTeX math,
  CSV tables, and embedded media
- **Study** — FSRS-7 scheduling; press an option (or keys `1`–`4`) to answer,
  instant feedback, explanation reveal, `Enter` for the next card
- **Browse** — a search DSL executed behind the backend contract:
  free text, `tag:` / `deck:` / `flag:` / `is:` filters, AND / OR / NOT,
  parentheses
- **Tags & flags** — tag management with merge, colored flag indicators
  (the one deliberate break from monochrome), suspend, leech handling
- **Stats & settings** — per-deck FSRS phase breakdown, retention, and an
  FSRS optimizer that trains weights on your review history
- **Export** — full library backup (decks, notes, cards, review log, weights)

Strict black/white/grey, JetBrains Mono everywhere, no ink splashes.

## Install

Download from [Releases](https://github.com/Sayantand938/glyph/releases):

- **Android** — `glyph-<version>-arm64-release.apk` (ARM64, signed)
- **Linux** — `glyph-<version>-x86_64.AppImage`

## Build from source

```sh
flutter pub get
flutter run -d linux                 # run on Linux desktop
flutter build linux --release         # Linux bundle
flutter build apk --release --target-platform android-arm64
```

Android release builds are signed when `~/android-signing-keys/glyph/`
exists on the machine (see "Signing" below); otherwise the APK is unsigned.

## Develop

```sh
flutter analyze                       # lint (must be clean)
flutter test                          # app widget tests
cd packages/glyph_core && dart test   # core unit tests (pure Dart)
```

### Architecture

```
lib/                    Flutter app shell — UI only, never imports Drift
packages/glyph_core/    Pure-Dart backend
  lib/src/domain/       deck, note, card, fsrs — immutable pure types
  lib/src/application/  the GlyphBackend contract, wire types, search DSL
  lib/src/infrastructure/ Drift database + backend impl + contract guard
```

All backend access goes through the `GlyphBackend` contract. The openers
wrap the Drift backend in `ContractGuardBackend`, so clients only ever see
results or `ApiFailure` — raw exceptions never cross the boundary. Runtime
bounds (`Limits`) are served by the backend and never mirrored in the
frontend. See `AGENTS.md` for the full engineering conventions.

### Signing (maintainers)

Android release signing follows the permanent runbook in
`~/android-signing-keys/README.md`: the keystore and passwords live outside
this repo, Gradle reads them at build time, and CI receives them as GitHub
Actions secrets. **Never commit a keystore or `signing.properties` — there
is no revoke for a self-signed certificate.**

## License

[MIT](LICENSE) — Copyright (c) 2026 Sayantan
