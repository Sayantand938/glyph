/// Input validation for the application layer. Rules live here in the
/// backend — clients never re-implement them.
library;

import '../domain/deck.dart';
import '../domain/note.dart';
import 'api_failure.dart';

/// Normalizes a raw deck name: trims, then enforces the domain rules.
///
/// Throws [ApiFailure] (400, field `name`) on a blank name or a name
/// over [DeckRules.nameMaxLength].
String normalizeDeckName(String raw) {
  final name = raw.trim();
  if (name.isEmpty) {
    throw const ApiFailure(400, 'Deck name is required', field: 'name');
  }
  if (name.length > DeckRules.nameMaxLength) {
    throw ApiFailure(
      400,
      'Deck name must be at most ${DeckRules.nameMaxLength} characters',
      field: 'name',
    );
  }
  return name;
}

/// Normalizes a REQUIRED note text field (question, options): trims,
/// rejects blank, enforces [NoteRules.textFieldMaxLength].
String normalizeRequiredNoteText(
  String raw, {
  required String field,
  required String label,
}) {
  final value = raw.trim();
  if (value.isEmpty) {
    throw ApiFailure(400, '$label is required', field: field);
  }
  if (value.length > NoteRules.textFieldMaxLength) {
    throw ApiFailure(
      400,
      '$label must be at most ${NoteRules.textFieldMaxLength} characters',
      field: field,
    );
  }
  return value;
}

/// Normalizes an OPTIONAL note text field (explanation, tags): trims,
/// allows empty, enforces [maxLength].
String normalizeOptionalNoteText(
  String raw, {
  required String field,
  required String label,
  required int maxLength,
}) {
  final value = raw.trim();
  if (value.length > maxLength) {
    throw ApiFailure(
      400,
      '$label must be at most $maxLength characters',
      field: field,
    );
  }
  return value;
}

/// Validates the answer: which option is correct, 1–4.
///
/// Throws [ApiFailure] (400, field `answer`) outside the range.
int normalizeAnswer(int answer) {
  if (answer < 1 || answer > NoteRules.answerOptionCount) {
    throw ApiFailure(
      400,
      'Answer must be between 1 and ${NoteRules.answerOptionCount}',
      field: 'answer',
    );
  }
  return answer;
}

/// Validates a comma-separated tags string beyond the total-length
/// check [normalizeOptionalNoteText] already does: every individual tag
/// name must fit [NoteRules.tagNameMaxLength].
///
/// Throws [ApiFailure] (400, field `tags`) on an over-long tag name.
void validateTagNames(String tags) {
  for (final name in splitTags(tags)) {
    if (name.length > NoteRules.tagNameMaxLength) {
      throw ApiFailure(
        400,
        'Tag names must be at most ${NoteRules.tagNameMaxLength} characters',
        field: 'tags',
      );
    }
  }
}
