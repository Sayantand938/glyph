# Changelog

## 1.0.8

- **Browse card**: state badge flows inline with tags (same Wrap) — looks like a tag pill

## 1.0.7

- **Browse card**: state badge + kebab menu align to top of card (CrossAxisAlignment.start)

## 1.0.6

- **Retention rate stat card**: added as 6th card in deck preview (3+3 grid on mobile, 6-in-a-row on desktop)

## 1.0.5

- **Study header**: stats wrap to second row on narrow screens (was cramped single row)
- **Swipe gesture**: robust swipe-right detection using drag distance + velocity

## 1.0.3

- **Mobile layout fixes** for deck preview page
  - Stat cards: responsive 3+2 grid on narrow screens (was 5-in-a-row with text wrapping)
  - Charts: donut + performance stack vertically on mobile
  - Donut chart: legend wraps below chart on very narrow screens
  - Reviews chart: 7 days on mobile (was 14), larger labels
  - Due forecast: larger day labels on mobile

## 1.0.2

- **Fix Android database path**: use `getApplicationDocumentsDirectory()` on mobile instead of hardcoded `/home/...` path
- **Fix JetBrains Mono font**: bundle TTF files as assets instead of runtime `google_fonts` download
- Add `path_provider` dependency
- Remove `google_fonts` dependency
- Make `MediaHelper.mediaDir` and `resolveMediaPath` async
- Update `NoteImage` to use `FutureBuilder` for async path resolution

## 1.0.0

- Initial version.
