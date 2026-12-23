/// Glyph headless CLI — core operations without the UI.
///
/// Every operation goes through the [GlyphBackend] contract, exactly
/// like the Flutter app; this file only parses arguments and prints
/// results. See CLI.md (repo root) for the command reference.
///
/// Usage:
///   dart run bin/glyph.dart [--db PATH] command [arguments]
///
/// Exit codes: 0 success, 1 usage error, 2 backend refusal (ApiFailure).
library;

import 'dart:convert';
import 'dart:io';

import 'package:args/args.dart';
import 'package:glyph_core/glyph_core.dart';
import 'package:glyph_core/glyph_core_infra.dart';

const _usage = '''
Glyph headless CLI — core operations without the UI.

Usage: glyph [--db PATH] <command> [arguments]

Global options:
  --db PATH   Database file
              (default: \$XDG_DATA_HOME/glyph/glyph.sqlite or
               ~/.local/share/glyph/glyph.sqlite)

Commands:
  decks list                              List decks with card counts
  decks create NAME                       Create a deck
  notes list --deck DECK                  List notes in a deck
  notes add --deck DECK [fields]          Add a note (strict schema)
  study list --deck DECK                  List due cards
  review CARD_ID pass|fail                Grade a card (FSRS-7)
  browse [QUERY] [--tag TAG] [--flag F]   Search notes across decks
  tags                                    List tags with note counts
  stats                                   Review count + FSRS status
  export --out FILE                       Export the library as JSON

DECK is a deck id or exact deck name. Note fields:
  --question Q (required)   --option1.. --option4 (required)
  --answer 1-4 (required)   --explanation E   --tags "a, b"

Flags: none, red, green, blue, yellow.
''';

String _defaultDbPath() {
  final xdg = Platform.environment['XDG_DATA_HOME'];
  final home = Platform.environment['HOME'] ?? '.';
  final base = (xdg != null && xdg.isNotEmpty)
      ? xdg
      : '$home/.local/share';
  return '$base/glyph/glyph.sqlite';
}

Future<int> _run(List<String> args) async {
  // Global options are extracted from the FRONT of the argv only —
  // command-specific options (--deck, --question, …) belong to the
  // subcommand parsers and must pass through untouched.
  String? dbPath;
  var rest = args;
  while (rest.isNotEmpty) {
    final head = rest.first;
    if (head == '--db') {
      if (rest.length < 2) throw ArgError('--db expects a path');
      dbPath = rest[1];
      rest = rest.sublist(2);
    } else if (head.startsWith('--db=')) {
      dbPath = head.substring('--db='.length);
      rest = rest.sublist(1);
    } else {
      break;
    }
  }
  if (rest.isEmpty) {
    stderr.write(_usage);
    return 1;
  }

  dbPath ??= _defaultDbPath();
  final dir = File(dbPath).parent;
  if (!dir.existsSync()) dir.createSync(recursive: true);

  final backend = openGlyphBackend(dbPath);
  try {
    return await _dispatch(backend, rest);
  } on ApiFailure catch (f) {
    stderr.writeln('error ${f.statusCode}: ${f.message}');
    return 2;
  } on ArgError catch (e) {
    stderr.writeln('usage error: ${e.message}');
    return 1;
  } on FormatException catch (e) {
    stderr.writeln('usage error: ${e.message}');
    return 1;
  } finally {
    await backend.close();
  }
}

/// Thrown for CLI usage errors (missing options, bad values).
class ArgError implements Exception {
  ArgError(this.message);
  final String message;
}

Future<int> _dispatch(GlyphBackend backend, List<String> rest) async {
  final command = rest[0];
  final args = rest.sublist(1);

  switch (command) {
    case 'decks':
      return _decks(backend, args);
    case 'notes':
      return _notes(backend, args);
    case 'study':
      return _study(backend, args);
    case 'review':
      return _review(backend, args);
    case 'browse':
      return _browse(backend, args);
    case 'tags':
      return _tags(backend);
    case 'stats':
      return _stats(backend);
    case 'export':
      return _export(backend, args);
    default:
      stderr.writeln('unknown command: $command');
      stderr.write(_usage);
      return 1;
  }
}

ArgParser _optionParser(void Function(ArgParser p) configure) {
  final p = ArgParser(allowTrailingOptions: true);
  configure(p);
  return p;
}

Future<int> _decks(GlyphBackend backend, List<String> args) async {
  if (args.isEmpty) throw ArgError('decks: expected list|create');
  switch (args[0]) {
    case 'list':
      final list = await backend.listDecks();
      for (final d in list.items) {
        stdout.writeln(
          '${d.deck.id}\t${d.deck.name}\t'
          'total=${d.totalCount} new=${d.newCount} due=${d.dueCount}',
        );
      }
      return 0;
    case 'create':
      if (args.length < 2) throw ArgError('decks create: expected NAME');
      final deck = await backend.createDeck(args.sublist(1).join(' '));
      stdout.writeln('created deck ${deck.id}: ${deck.name}');
      return 0;
    default:
      throw ArgError('decks: unknown subcommand ${args[0]}');
  }
}

/// Resolves --deck (id or exact name) to a deck id.
Future<int> _resolveDeck(GlyphBackend backend, ArgResults options) async {
  final raw = options['deck'] as String?;
  if (raw == null || raw.isEmpty) {
    throw ArgError('missing required --deck DECK');
  }
  final id = int.tryParse(raw);
  if (id != null) return id;
  final list = await backend.listDecks();
  for (final d in list.items) {
    if (d.deck.name == raw) return d.deck.id;
  }
  throw ArgError('no deck named "$raw"');
}

Future<int> _notes(GlyphBackend backend, List<String> args) async {
  if (args.isEmpty) throw ArgError('notes: expected list|add');
  switch (args[0]) {
    case 'list':
      final options = _optionParser(
        (p) => p.addOption('deck', mandatory: true),
      ).parse(args.sublist(1));
      final deckId = await _resolveDeck(backend, options);
      final list = await backend.listNotes(deckId);
      for (final n in list.items) {
        stdout.writeln(
          '${n.id}\t${n.question}\t[${n.tags}]',
        );
      }
      return 0;
    case 'add':
      final options = _optionParser((p) {
        p
          ..addOption('deck', mandatory: true)
          ..addOption('question', mandatory: true)
          ..addOption('option1', mandatory: true)
          ..addOption('option2', mandatory: true)
          ..addOption('option3', mandatory: true)
          ..addOption('option4', mandatory: true)
          ..addOption('answer', mandatory: true)
          ..addOption('explanation', defaultsTo: '')
          ..addOption('tags', defaultsTo: '');
      }).parse(args.sublist(1));
      final deckId = await _resolveDeck(backend, options);
      final answer = int.tryParse(options['answer'] as String);
      if (answer == null) throw ArgError('--answer must be 1-4');
      final note = await backend.createNote(
        deckId,
        NoteInput(
          question: options['question'] as String,
          option1: options['option1'] as String,
          option2: options['option2'] as String,
          option3: options['option3'] as String,
          option4: options['option4'] as String,
          answer: answer,
          explanation: options['explanation'] as String,
          tags: options['tags'] as String,
        ),
      );
      stdout.writeln('created note ${note.id} in deck $deckId');
      return 0;
    default:
      throw ArgError('notes: unknown subcommand ${args[0]}');
  }
}

Future<int> _study(GlyphBackend backend, List<String> args) async {
  if (args.isEmpty || args[0] != 'list') {
    throw ArgError('study: expected list --deck DECK');
  }
  final options = _optionParser(
    (p) => p.addOption('deck', mandatory: true),
  ).parse(args.sublist(1));
  final deckId = await _resolveDeck(backend, options);
  final list = await backend.listDueCards(deckId);
  for (final item in list.items) {
    stdout.writeln(
      'card=${item.card.id}\t${item.note.question}',
    );
  }
  stdout.writeln('${list.totalItems} due');
  final next = list.nextDueAt;
  if (next != null) stdout.writeln('next due: ${next.toIso8601String()}');
  return 0;
}

Future<int> _review(GlyphBackend backend, List<String> args) async {
  if (args.length != 2) {
    throw ArgError('review: expected CARD_ID pass|fail');
  }
  final cardId = int.tryParse(args[0]);
  if (cardId == null) throw ArgError('review: CARD_ID must be an integer');
  final grade = switch (args[1]) {
    'pass' => ReviewGrade.pass,
    'fail' => ReviewGrade.fail,
    _ => throw ArgError('review: grade must be pass|fail'),
  };
  final result = await backend.reviewCard(cardId, grade);
  stdout.writeln(
    'reviewed card $cardId: ${args[1]} — '
    'next interval ${result.scheduledDays.toStringAsFixed(2)}d',
  );
  return 0;
}

Future<int> _browse(GlyphBackend backend, List<String> args) async {
  final options = _optionParser((p) {
    p
      ..addOption('tag')
      ..addOption('flag');
  }).parse(args);
  final flagRaw = options['flag'] as String?;
  final list = await backend.searchNotes(
    options.rest.join(' '),
    tag: options['tag'] as String?,
    flag: flagRaw == null
        ? null
        : CardFlag.values.asNameMap()[flagRaw] ??
              (throw ArgError('unknown flag: $flagRaw')),
  );
  for (final item in list.items) {
    stdout.writeln(
      '${item.note.id}\t${item.note.question}\t'
      '[${item.deckName}]${item.suspended ? " (suspended)" : ""}',
    );
  }
  stdout.writeln('${list.totalItems} result(s)');
  return 0;
}

Future<int> _tags(GlyphBackend backend) async {
  final list = await backend.listTags();
  for (final t in list.items) {
    stdout.writeln('${t.id}\t${t.name}\t${t.noteCount} note(s)');
  }
  return 0;
}

Future<int> _stats(GlyphBackend backend) async {
  final count = await backend.getReviewCount();
  final weights = await backend.getFsrsWeights();
  final threshold = backend.limits.fsrsOptimizationMinReviews;
  stdout.writeln('reviews: $count / $threshold');
  stdout.writeln(
    'fsrs weights: ${weights.length} params '
    '(optimization ${count >= threshold ? "unlocked" : "locked"})',
  );
  return 0;
}

Future<int> _export(GlyphBackend backend, List<String> args) async {
  final options = _optionParser(
    (p) => p.addOption('out', mandatory: true),
  ).parse(args);
  final out = options['out'] as String;
  final data = await backend.exportData();
  final json = {
    'version': 1,
    'exportedAt': DateTime.now().toUtc().toIso8601String(),
    'decks': [
      for (final d in data.decks)
        {
          'id': d.id,
          'name': d.name,
          'createdAt': d.createdAt.toIso8601String(),
        },
    ],
    'notes': [
      for (final n in data.notes)
        {
          'id': n.id,
          'deckId': n.deckId,
          'question': n.question,
          'option1': n.option1,
          'option2': n.option2,
          'option3': n.option3,
          'option4': n.option4,
          'answer': n.answer,
          'explanation': n.explanation,
          'tags': n.tags,
          'createdAt': n.createdAt.toIso8601String(),
        },
    ],
    'cards': [
      for (final c in data.cards)
        {
          'id': c.id,
          'noteId': c.noteId,
          'deckId': c.deckId,
          'stability': c.stability,
          'difficulty': c.difficulty,
          'stabilityFast': c.stabilityFast,
          'due': c.due.toIso8601String(),
          'reps': c.reps,
          'lapses': c.lapses,
          'lastReview': c.lastReview?.toIso8601String(),
          'suspended': c.suspended,
          'flag': c.flag.name,
        },
    ],
    'reviews': {'count': data.reviewCount},
    'fsrs': {
      'weights': data.fsrsWeights,
      'optimized': data.fsrsOptimized,
    },
  };
  File(out).writeAsStringSync(
    const JsonEncoder.withIndent('  ').convert(json),
  );
  stdout.writeln(
    'exported ${data.decks.length} deck(s), ${data.notes.length} note(s), '
    '${data.cards.length} card(s) to $out',
  );
  return 0;
}

Future<void> main(List<String> args) async {
  final code = await _run(args);
  exitCode = code;
}
