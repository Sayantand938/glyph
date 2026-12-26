# Glyph

A spaced-repetition flashcard app with multiple frontends sharing a common Dart core.

## Project Structure

```
Glyph/
├── shared/          # Shared SVG icons (single source of truth)
├── dart_engine/     # Pure Dart core — Drift database, models, business logic
├── dart_server/     # HTTP API server (shelf) — exposes dart_engine over REST
├── react_ui/        # React + Vite + Tailwind CSS web frontend
└── flutter_ui/      # Flutter desktop frontend (embedded database, no server needed)
```

## Architecture

```
                    ┌─────────────────┐
                    │  dart_engine    │
                    │  (Drift + SQLite)│
                    └────────┬────────┘
                             │
              ┌──────────────┼──────────────┐
              │              │              │
       ┌──────▼──────┐ ┌─────▼─────┐ ┌─────▼──────┐
       │ dart_server │ │ flutter_ui│ │  react_ui   │
       │  (shelf API)│ │ (embedded)│ │ (via HTTP)  │
       └──────┬──────┘ └───────────┘ └──────┬──────┘
              │                             │
              └─────────── HTTP ────────────┘
```

- **Flutter** embeds `dart_engine` directly — no server needed, fully offline.
- **React** talks to `dart_server` over HTTP REST API.
- **Shared icons** in `shared/icons/` are copied to both frontends for pixel-identical rendering.

## Data Model

```
Decks                          Notes (MCQ)
├── id (PK)                    ├── id (PK)
├── name                       ├── deckId ──→ Decks.id
├── createdAt                  ├── question
├── updatedAt                  ├── option1..option4
                               ├── answer (1-4)
                               ├── explanation (optional)
                               ├── tags (optional)
                               ├── createdAt
                               └── updatedAt
```

## Getting Started

### Backend (for React)
```bash
cd dart_server && dart run bin/server.dart
# Default port: 8080. Env: PORT, GLYPH_DB_PATH
```

### React Frontend
```bash
cd react_ui && npm install && npm run dev
# Env: VITE_API_URL (default: http://localhost:8080)
```

### Flutter Frontend
```bash
cd flutter_ui && flutter run -d linux
# Uses embedded database — no server needed
```

### Engine Tests
```bash
cd dart_engine && dart test
```

## Tech Stack

| Component | Technology |
|-----------|-----------|
| Core engine | Pure Dart, Drift ORM, SQLite |
| Server | shelf, shelf_router |
| Web UI | React 19, Vite, Tailwind CSS 4, JetBrains Mono |
| Desktop UI | Flutter 3, Material 3, flutter_svg, google_fonts |
| Icons | Shared SVG files (stroke=currentColor) |
