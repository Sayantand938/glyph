/// Fuzzy note search — pure Dart, no Drift, no Flutter.
///
/// A query matches a note when every whitespace-separated token of the
/// query appears as a case-insensitive substring somewhere in the
/// note's searchable text: question, options, explanation, tags, and
/// the deck name. A blank query matches everything, so browse can list
/// all notes with an empty search field.
library;

import 'note.dart';

/// The note's searchable text — every field a user might look a note
/// up by, plus its deck name — lowercased for case-insensitive match.
String searchableText(Note note, String deckName) {
  return [
    note.question,
    note.option1,
    note.option2,
    note.option3,
    note.option4,
    note.explanation,
    note.tags,
    deckName,
  ].join('\n').toLowerCase();
}

/// Whether [note] (in the deck named [deckName]) matches [query].
/// Every token must match; token order does not matter.
bool noteMatchesQuery(Note note, String deckName, String query) {
  final tokens = query
      .toLowerCase()
      .split(RegExp(r'\s+'))
      .where((t) => t.isNotEmpty)
      .toList();
  if (tokens.isEmpty) return true;
  final text = searchableText(note, deckName);
  return tokens.every(text.contains);
}
