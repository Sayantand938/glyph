/// Drift row → domain mappers. Kept in their own file so the backend
/// implementation stays small; pure functions, no state.
///
/// [toNote] takes the note's tags as a parameter: since v6 tags are
/// normalized into [Tags]/[NoteTags] and reconstructed into the
/// comma-separated string by the backend at read time.
library;

import '../domain/card.dart';
import '../domain/note.dart';
import 'database.dart' as db;

Card toCard(db.Card r) => Card(
      id: r.id,
      noteId: r.noteId,
      deckId: r.deckId,
      createdAt: r.createdAt,
      stability: r.stability,
      difficulty: r.difficulty,
      stabilityFast: r.stabilityFast,
      due: r.due,
      reps: r.reps,
      lapses: r.lapses,
      lastReview: r.lastReview,
      suspended: r.suspended,
      flag: CardFlag.fromStorage(r.flag),
    );

Note toNote(db.Note r, {String tags = ''}) => Note(
      id: r.id,
      deckId: r.deckId,
      question: r.question,
      option1: r.option1,
      option2: r.option2,
      option3: r.option3,
      option4: r.option4,
      answer: r.answer,
      explanation: r.explanation,
      tags: tags,
      createdAt: r.createdAt,
    );
