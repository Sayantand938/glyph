# Glyph Search DSL

The query language for the **Browse** screen's search field. Type a query,
press **Enter** (PC) or the keyboard's **search key** (mobile) to run it —
results also update live as you type (300 ms debounce).

- Parser: `lib/shared/search/query_parser.dart` (`parseQuery`)
- AST: `lib/shared/search/query_ast.dart` (`QueryNode` hierarchy)
- Evaluator: `lib/shared/search/query_evaluator.dart` (`evaluateQuery`)
- UI: `lib/features/browse/browse_screen.dart`

Filtering happens **client-side**: the screen fetches all notes via
`backend.searchNotes('')` and evaluates the AST against each `BrowseNote`.
Parse errors (unknown field, unknown value, bad syntax) surface inline as
an error card with the position of the problem.

## Quick reference

| Syntax | Meaning |
| --- | --- |
| `word` | Free text — all words must appear in the note |
| `"exact phrase"` | Exact substring match |
| `tag:spanish` | Note has the tag `spanish` |
| `deck:French` | Note belongs to deck `French` |
| `flag:red` | Card flag is red (`red` / `yellow` / `green` / `none`) |
| `is:new` | Never reviewed (`reps == 0`) |
| `is:due` | In the study queue right now |
| `is:suspended` | Card is suspended |
| `is:flagged` | Card has any flag |
| `is:leeched` | Lapses ≥ 8 (`CardRules.leechLimit`) |
| `a b` | Implicit AND — both must match |
| `a OR b` | Either matches |
| `-a` / `NOT a` | Negation |
| `(a OR b) c` | Parentheses group |

## Fields

### `tag:<name>`

Matches against the note's comma-separated tags, case-insensitive, exact
tag name (not substring):

```
tag:spanish
tag:basics -tag:advanced
```

### `deck:<name>`

Matches the deck name, case-insensitive, exact (not substring). Filter
values are single tokens — a deck name containing spaces **cannot** be
expressed in the DSL (quoting only works for free text); match by another
field or use a space-free deck name:

```
deck:French
deck:spanish is:due
```

### `flag:<color>`

Card flag. Known values: `red`, `yellow`, `green`, `none`
(case-insensitive). Unknown values are a parse error.

```
flag:red
-flag:none is:flagged
```

### `is:<state>`

Card state. Known values: `new`, `due`, `suspended`, `flagged`, `leeched`.

| Value | Matches when |
| --- | --- |
| `new` | `reps == 0` — never reviewed |
| `due` | Due date has passed **and** not suspended **and** not a leech — mirrors the backend's due-list rule, so Browse agrees with what Study serves |
| `suspended` | User-suspended |
| `flagged` | Any flag set (`flag != none`) |
| `leeched` | `lapses >= 8` (`CardRules.leechLimit`) |

```
is:new
is:due -is:suspended
deck:Spanish is:leeched
```

### Free text and phrases

Bare words search the question, all four options, and the explanation
(case-insensitive). A bare word matches when **all** its whitespace-separated
words appear in at least one field. A quoted phrase is an exact substring
match against any one field.

```
capital
"capital of spain"
hello goodbye
```

Tags are **not** searched by free text — use `tag:` for those.

### Numeric fields (parsed, not yet filtering)

`stability:`, `difficulty:`, `retrievability:` accept comparison operators
`>=`, `<=`, `>`, `<` (equality is the default):

```
stability:>=30
difficulty:<5
retrievability:>0.9
```

These parse into the AST with the operator attached but currently **no-op**
(match everything): `BrowseNote` does not yet carry FSRS memory-state data.
They are reserved for when the contract serves `stability` / `difficulty`.

## Operators and precedence

From loosest to tightest binding:

1. `OR` (keyword, case-insensitive, must be whitespace/paren-bounded)
2. AND — implicit on whitespace, or the explicit `AND` keyword
3. `NOT` keyword or `-` prefix (binds to the next unary expression)
4. Parentheses `( ... )`, filters, phrases, words

```
tag:spanish -is:suspended OR tag:french flag:red
```

parses as: `(tag:spanish AND NOT is:suspended) OR (tag:french AND flag:red)`.

## Errors

Parse errors throw `FormatException` with a message and position, shown
inline in Browse instead of results:

- `Unknown filter field "foo"` — field not in the known set
- `Unknown is value "onfire"` / `Unknown flag value "blue"`
- `Missing value for filter "tag:"`
- `Unterminated quoted phrase`, `Missing closing parenthesis`
- `Operator gt requires a numeric value, got "abc"`

## Examples

```
# Everything due in the Spanish deck
deck:Spanish is:due

# New cards, any deck
is:new

# Flagged cards that are not suspended
is:flagged -is:suspended

# Spanish or French, but only due ones
(deck:Spanish OR deck:French) is:due

# Free text combined with filters
"capital of spain" tag:geography

# Leeches in a specific deck (candidates for deletion)
deck:Spanish is:leeched
```

## Implementation notes

- Empty/whitespace query → `parseQuery` returns `null` → matches everything.
- Filter fields must be lowercase letters (`^[a-z]+$`) and in the known set;
  values are single tokens (no spaces) — quote only works for free text.
- `is:` / `flag:` values are validated at parse time; `tag:` / `deck:` values
  are not (they simply match nothing if absent).
- Evaluation is pure and synchronous — no I/O, easily unit-tested
  (`test/search/query_parser_test.dart`, `test/search/query_evaluator_test.dart`).
