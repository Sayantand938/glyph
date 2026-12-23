/// DSL query evaluator for Glyph's note search.
///
/// Evaluates a [QueryNode] AST (from `query_ast.dart`) against a
/// [BrowseNote] and returns whether the note matches. Pure — no I/O.
/// Lives in the core so every backend executes the same query
/// language; frontends send the query string and never filter
/// datasets themselves.
///
/// Free text (bare words and quoted phrases) searches the question,
/// options, explanation, tags and deck name — the same fields as
/// [noteMatchesQuery], so the DSL is a superset of the simple search.
///
/// Supported filters:
/// - `tag:<value>`     — note tags (comma-separated), case-insensitive
/// - `deck:<value>`    — deck name, case-insensitive
/// - `flag:<value>`    — card flag name (none/red/yellow/green)
/// - `is:suspended`    — card is suspended
/// - `is:flagged`      — card has any flag
/// - `is:new`          — never reviewed (reps == 0)
/// - `is:due`          — in the study queue: not suspended, not a
///   leech, and the due date has passed (mirrors the backend's
///   due-list rule)
/// - `is:leeched`      — lapses >= CardRules.leechLimit
/// - `stability:`, `difficulty:`, `retrievability:` — no-op (FSRS memory
///   data not in BrowseNote; backend support needed). The operator is
///   parsed but does not filter.
library;

import '../../domain/card.dart';
import '../../domain/note.dart';
import '../../domain/note_search.dart';
import '../contract.dart';

import 'query_ast.dart';

/// Whether [note] matches the query [node]. A null node (empty query)
/// matches everything.
bool evaluateQuery(QueryNode? node, BrowseNote note) {
  if (node == null) return true;
  return _evaluate(node, note);
}

bool _evaluate(QueryNode node, BrowseNote note) {
  return switch (node) {
    TextNode(:final text, :final phrase) => _matchText(text, phrase, note),
    FilterNode(:final field, :final value, :final operator) =>
      _matchFilter(field, value, operator, note),
    AndNode(:final left, :final right) =>
      _evaluate(left, note) && _evaluate(right, note),
    OrNode(:final left, :final right) =>
      _evaluate(left, note) || _evaluate(right, note),
    NotNode(:final child) => !_evaluate(child, note),
  };
}

// ---- TextNode ----

bool _matchText(String text, bool phrase, BrowseNote note) {
  // Free text searches the same fields the backend's simple token
  // search has always covered — question, options, explanation, tags
  // and deck name (domain/note_search.dart) — so DSL queries are a
  // strict superset of the old search behavior.
  if (phrase) {
    // Exact substring against the joined searchable text.
    return searchableText(note.note, note.deckName)
        .contains(text.toLowerCase());
  }
  // Every word must appear somewhere in the searchable text.
  return noteMatchesQuery(note.note, note.deckName, text);
}

// ---- FilterNode ----

bool _matchFilter(
  String field,
  String value,
  FilterOperator operator,
  BrowseNote note,
) {
  final fieldLower = field.toLowerCase();
  final valueLower = value.toLowerCase();
  switch (fieldLower) {
    case 'tag':
      return splitTags(note.note.tags)
          .any((t) => t.toLowerCase() == valueLower);
    case 'deck':
      return note.deckName.toLowerCase() == valueLower;
    case 'flag':
      return note.flag.name.toLowerCase() == valueLower;
    case 'is':
      return _matchIs(valueLower, note);
    case 'stability':
    case 'difficulty':
    case 'retrievability':
      // FSRS data not in BrowseNote — no-op. The operator is parsed
      // (part of the node) but does not filter yet.
      return true;
    default:
      throw FormatException('Unknown filter field: $field');
  }
}

bool _matchIs(String value, BrowseNote note) {
  switch (value) {
    case 'suspended':
      return note.suspended;
    case 'flagged':
      return note.flag != CardFlag.none;
    case 'new':
      return note.reps == 0;
    case 'leeched':
      return note.lapses >= CardRules.leechLimit;
    case 'due':
      // Mirrors the backend's due-list rule: suspended cards and
      // leeches leave the queue; the rest are due once due <= now.
      return !note.suspended &&
          note.lapses < CardRules.leechLimit &&
          !note.due.isAfter(DateTime.now());
    default:
      throw FormatException('Unknown is: filter value: $value');
  }
}

// ---- FilterOperator (numeric fields, currently no-op) ----

/// Applies a [FilterOperator] to a numeric comparison. Structure in
/// place for when FSRS data reaches BrowseNote.
bool applyFilterOperator(FilterOperator operator, num value, num target) {
  switch (operator) {
    case FilterOperator.eq:
      return value == target;
    case FilterOperator.gt:
      return value > target;
    case FilterOperator.lt:
      return value < target;
    case FilterOperator.gte:
      return value >= target;
    case FilterOperator.lte:
      return value <= target;
  }
}
