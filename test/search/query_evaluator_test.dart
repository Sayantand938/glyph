import 'package:flutter_test/flutter_test.dart';
import 'package:glyph/shared/search/query_ast.dart';
import 'package:glyph/shared/search/query_evaluator.dart';
import 'package:glyph_core/glyph_core.dart';

BrowseNote makeNote({
  String question = 'What is the capital of Spain?',
  String option1 = 'Madrid',
  String option2 = 'Barcelona',
  String option3 = 'Valencia',
  String option4 = 'Seville',
  String explanation = 'Madrid is the capital.',
  String tags = 'spanish,geography,europe',
  String deckName = 'Geography',
  bool suspended = false,
  CardFlag flag = CardFlag.none,
  int reps = 0,
  int lapses = 0,
  DateTime? due,
}) {
  return BrowseNote(
    note: Note(
      id: 1,
      deckId: 1,
      question: question,
      option1: option1,
      option2: option2,
      option3: option3,
      option4: option4,
      answer: 1,
      explanation: explanation,
      tags: tags,
      createdAt: DateTime(2024, 1, 1),
    ),
    deckName: deckName,
    cardId: 1,
    suspended: suspended,
    flag: flag,
    reps: reps,
    lapses: lapses,
    due: due ?? DateTime(2024, 1, 1),
  );
}

void main() {
  group('TextNode', () {
    test('matches question text (case-insensitive)', () {
      final note = makeNote();
      expect(
        evaluateQuery(TextNode('CAPITAL'), note),
        isTrue,
      );
      expect(
        evaluateQuery(TextNode('capital of spain'), note),
        isTrue,
      );
    });

    test('matches option and explanation text', () {
      final note = makeNote();
      expect(evaluateQuery(TextNode('madrid'), note), isTrue);
      expect(evaluateQuery(TextNode('capital.'), note), isTrue);
    });

    test('phrase matches exact substring', () {
      final note = makeNote();
      expect(
        evaluateQuery(TextNode('capital of spain', phrase: true), note),
        isTrue,
      );
      // Words present but not as an exact phrase.
      expect(
        evaluateQuery(TextNode('spain capital', phrase: true), note),
        isFalse,
      );
    });

    test('non-phrase requires all words', () {
      final note = makeNote();
      expect(evaluateQuery(TextNode('spain capital'), note), isTrue);
      expect(evaluateQuery(TextNode('spain nonexistent'), note), isFalse);
    });

    test('does not match absent text', () {
      final note = makeNote();
      expect(evaluateQuery(TextNode('zebra'), note), isFalse);
    });
  });

  group('FilterNode', () {
    test('tag matches tag in comma-separated list', () {
      final note = makeNote();
      expect(
        evaluateQuery(FilterNode('tag', 'geography'), note),
        isTrue,
      );
      expect(
        evaluateQuery(FilterNode('tag', 'russia'), note),
        isFalse,
      );
    });

    test('tag is case-insensitive', () {
      final note = makeNote();
      expect(
        evaluateQuery(FilterNode('tag', 'SPANISH'), note),
        isTrue,
      );
      expect(
        evaluateQuery(FilterNode('tag', 'Geography'), note),
        isTrue,
      );
    });

    test('deck matches deckName case-insensitively', () {
      final note = makeNote(deckName: 'Geography');
      expect(
        evaluateQuery(FilterNode('deck', 'geography'), note),
        isTrue,
      );
      expect(
        evaluateQuery(FilterNode('deck', 'GEOGRAPHY'), note),
        isTrue,
      );
      expect(
        evaluateQuery(FilterNode('deck', 'History'), note),
        isFalse,
      );
    });

    test('flag:red matches red flag', () {
      final note = makeNote(flag: CardFlag.red);
      expect(
        evaluateQuery(FilterNode('flag', 'red'), note),
        isTrue,
      );
    });

    test('flag:none matches none flag', () {
      final note = makeNote(flag: CardFlag.none);
      expect(
        evaluateQuery(FilterNode('flag', 'none'), note),
        isTrue,
      );
      final redNote = makeNote(flag: CardFlag.red);
      expect(
        evaluateQuery(FilterNode('flag', 'none'), redNote),
        isFalse,
      );
    });

    test('flag is case-insensitive', () {
      final note = makeNote(flag: CardFlag.yellow);
      expect(
        evaluateQuery(FilterNode('flag', 'YELLOW'), note),
        isTrue,
      );
    });

    test('is:suspended matches suspended=true', () {
      final suspended = makeNote(suspended: true);
      expect(
        evaluateQuery(FilterNode('is', 'suspended'), suspended),
        isTrue,
      );
      final active = makeNote(suspended: false);
      expect(
        evaluateQuery(FilterNode('is', 'suspended'), active),
        isFalse,
      );
    });

    test('is:flagged matches flag != none', () {
      final flagged = makeNote(flag: CardFlag.green);
      expect(
        evaluateQuery(FilterNode('is', 'flagged'), flagged),
        isTrue,
      );
      final unflagged = makeNote(flag: CardFlag.none);
      expect(
        evaluateQuery(FilterNode('is', 'flagged'), unflagged),
        isFalse,
      );
    });

    test('is:new matches reps == 0', () {
      final fresh = makeNote(reps: 0);
      expect(evaluateQuery(FilterNode('is', 'new'), fresh), isTrue);
      final reviewed = makeNote(reps: 3);
      expect(evaluateQuery(FilterNode('is', 'new'), reviewed), isFalse);
    });

    test('is:leeched matches lapses >= leech limit', () {
      final leech = makeNote(lapses: CardRules.leechLimit);
      expect(evaluateQuery(FilterNode('is', 'leeched'), leech), isTrue);
      final ok = makeNote(lapses: CardRules.leechLimit - 1);
      expect(evaluateQuery(FilterNode('is', 'leeched'), ok), isFalse);
    });

    test('is:due matches past-due, active cards only', () {
      final past = DateTime.now().subtract(const Duration(days: 1));
      final future = DateTime.now().add(const Duration(days: 1));
      // Due and in the queue.
      expect(
        evaluateQuery(FilterNode('is', 'due'), makeNote(due: past)),
        isTrue,
      );
      // Not yet due.
      expect(
        evaluateQuery(FilterNode('is', 'due'), makeNote(due: future)),
        isFalse,
      );
      // Suspended cards leave the due list even when past due.
      expect(
        evaluateQuery(
          FilterNode('is', 'due'),
          makeNote(due: past, suspended: true),
        ),
        isFalse,
      );
      // Leeches leave the due list even when past due.
      expect(
        evaluateQuery(
          FilterNode('is', 'due'),
          makeNote(due: past, lapses: CardRules.leechLimit),
        ),
        isFalse,
      );
    });

    test('numeric fields are no-ops (return true)', () {
      final note = makeNote();
      expect(
        evaluateQuery(
          FilterNode('stability', '30', operator: FilterOperator.gt),
          note,
        ),
        isTrue,
      );
      expect(
        evaluateQuery(
          FilterNode('difficulty', '5', operator: FilterOperator.lte),
          note,
        ),
        isTrue,
      );
      expect(
        evaluateQuery(
          FilterNode(
            'retrievability',
            '0.9',
            operator: FilterOperator.gte,
          ),
          note,
        ),
        isTrue,
      );
    });

    test('unknown field throws FormatException', () {
      final note = makeNote();
      expect(
        () => evaluateQuery(FilterNode('bogus', 'x'), note),
        throwsFormatException,
      );
    });
  });

  group('logical nodes', () {
    test('AndNode: both must match', () {
      final note = makeNote();
      final and = AndNode(
        TextNode('capital'),
        FilterNode('tag', 'geography'),
      );
      expect(evaluateQuery(and, note), isTrue);

      final andFail = AndNode(
        TextNode('capital'),
        FilterNode('tag', 'russia'),
      );
      expect(evaluateQuery(andFail, note), isFalse);
    });

    test('OrNode: either matches', () {
      final note = makeNote();
      final or = OrNode(
        TextNode('zebra'),
        FilterNode('tag', 'geography'),
      );
      expect(evaluateQuery(or, note), isTrue);

      final orFail = OrNode(
        TextNode('zebra'),
        FilterNode('tag', 'russia'),
      );
      expect(evaluateQuery(orFail, note), isFalse);
    });

    test('NotNode: inverts result', () {
      final note = makeNote();
      expect(
        evaluateQuery(NotNode(TextNode('capital')), note),
        isFalse,
      );
      expect(
        evaluateQuery(NotNode(TextNode('zebra')), note),
        isTrue,
      );
    });
  });

  group('evaluateQuery', () {
    test('null node matches all', () {
      final note = makeNote();
      expect(evaluateQuery(null, note), isTrue);
    });

    test('complex: tag AND not suspended', () {
      final note = makeNote(tags: 'spanish,geography', suspended: false);
      final query = AndNode(
        FilterNode('tag', 'spanish'),
        NotNode(FilterNode('is', 'suspended')),
      );
      expect(evaluateQuery(query, note), isTrue);

      final suspendedNote = makeNote(
        tags: 'spanish,geography',
        suspended: true,
      );
      expect(evaluateQuery(query, suspendedNote), isFalse);

      final wrongTag = makeNote(tags: 'french', suspended: false);
      expect(evaluateQuery(query, wrongTag), isFalse);
    });
  });
}
