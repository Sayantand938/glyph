/// Domain types for notes and cards. Pure Dart — no `dart:io`, no Drift.
///
/// Anki-style model: a deck holds notes, and each note generates cards.
/// For now the generation rule is 1:1 — one note produces exactly one
/// card — owned by the backend, never by clients.
///
/// The note schema is strict (multiple-choice question shape):
/// question, option_1..option_4, answer (1–4), explanation, tags.
library;

import 'deck.dart';

/// A note — a multiple-choice question belonging to a deck.
class Note {
  const Note({
    required this.id,
    required this.deckId,
    required this.question,
    required this.option1,
    required this.option2,
    required this.option3,
    required this.option4,
    required this.answer,
    required this.explanation,
    required this.tags,
    required this.createdAt,
  });

  final int id;
  final int deckId;
  final String question;
  final String option1;
  final String option2;
  final String option3;
  final String option4;

  /// Which option is correct: 1–4 (maps to option1–option4).
  final int answer;

  /// Optional explanation shown after answering.
  final String explanation;

  /// Optional comma-separated tags, e.g. "spanish,verbs".
  final String tags;

  final DateTime createdAt;

  /// The option texts in order (option1..option4). Clients read this
  /// instead of enumerating the fields themselves, so the field
  /// layout stays a backend-side concern; how many are shown comes
  /// from [Limits.answerOptionCount].
  List<String> get options => [option1, option2, option3, option4];
}

/// A deck together with its live counts. Counts are SQL aggregates
/// computed at read time.
class DeckDetail {
  const DeckDetail({
    required this.deck,
    required this.noteCount,
    required this.cardCount,
  });

  final Deck deck;
  final int noteCount;
  final int cardCount;
}

/// Domain rules and limits for notes. Single source of truth — surfaced
/// to clients through [Limits].
abstract final class NoteRules {
  /// Maximum length of question / option / explanation text.
  static const int textFieldMaxLength = 1000;

  /// Maximum length of the comma-separated tags string.
  static const int tagsMaxLength = 200;

  /// Maximum length of a single tag name.
  static const int tagNameMaxLength = 50;

  /// Number of options; valid answers are 1..answerOptionCount.
  static const int answerOptionCount = 4;
}

/// Splits a comma-separated tags string into normalized tag names:
/// trimmed, non-empty, deduplicated case-insensitively (first spelling
/// wins). Pure — shared by validation, the backend and clients.
List<String> splitTags(String raw) {
  final seen = <String>{};
  final result = <String>[];
  for (final part in raw.split(',')) {
    final name = part.trim();
    if (name.isEmpty) continue;
    if (seen.add(name.toLowerCase())) result.add(name);
  }
  return result;
}
