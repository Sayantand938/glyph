# Glyph Headless CLI

Core operations without the UI — scripting, CI, and quick data entry.
Every command goes through the same `GlyphBackend` contract as the
Flutter app, against the same SQLite database file.

## Running

```sh
cd packages/glyph_core
dart run bin/glyph.dart [--db PATH] <command> [arguments]
```

`--db PATH` selects the database file. Default:
`$XDG_DATA_HOME/glyph/glyph.sqlite`, or `~/.local/share/glyph/glyph.sqlite`
when `XDG_DATA_HOME` is unset. The file and its parent directory are
created on first use. To operate on the same library as the desktop
app, pass the app's database path (see the app's app-support
directory).

## Exit codes

| Code | Meaning |
|------|---------|
| 0 | Success |
| 1 | Usage error (bad arguments, unknown command/deck) |
| 2 | Backend refusal (`ApiFailure` — validation, not-found, suspended card, optimization gate); message on stderr |

## Commands

### Decks

```sh
glyph decks list                      # id, name, total/new/due counts
glyph decks create "Spanish"          # creates a deck
```

### Notes

```sh
glyph notes list --deck DECK
glyph notes add --deck DECK \
   --question "How do you say hello?" \
   --option1 "Hola" --option2 "Adios" \
   --option3 "Gracias" --option4 "Por favor" \
   --answer 1 \
   --explanation "Common greeting" \
   --tags "spanish, basics"
```

`DECK` is a deck id or an exact deck name. `--answer` is 1–4.
Validation is identical to the app (same contract): refusals exit 2
with the field-specific message.

### Study & review

```sh
glyph study list --deck DECK          # due cards: card=<id> <question>
glyph review CARD_ID pass             # FSRS Good
glyph review CARD_ID fail             # FSRS Again
```

`study list` also prints the total due count and the next scheduled
due date. Reviewing a suspended card is refused (exit 2).

### Browse & tags

```sh
glyph browse hello                    # token search across all decks
glyph browse --tag spanish            # filter by tag
glyph browse --flag red               # filter by flag
glyph tags                            # id, name, note count
```

Flags: `none`, `red`, `green`, `blue`, `yellow`.

### Stats & export

```sh
glyph stats                           # review count vs the 10,000
                                      # optimization gate, FSRS status
glyph export --out backup.json        # full library as JSON
```

The export contains decks, notes (with tag strings), cards (with FSRS
schedule state, suspended/flag), the review count, and the active FSRS
weights — enough to reconstruct the library. `fsrs.optimized` tells
whether the weights are trained or the FSRS-7 defaults.

## Examples

```sh
# Quick entry script
glyph decks create "French"
glyph notes add --deck French \
  --question "How do you say goodbye?" \
  --option1 "Au revoir" --option2 "Bonjour" \
  --option3 "Merci" --option4 "Salut" \
  --answer 1 --tags "french"

# CI smoke test against a throwaway database
glyph --db /tmp/ci.sqlite decks create "CI"
glyph --db /tmp/ci.sqlite stats
```
