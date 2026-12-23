/// End-to-end scheduling audit on a COPY of the seeded database:
/// drives real pass/fail flows through the [GlyphBackend] contract and
/// dumps the resulting FSRS schedule for inspection.
///
/// Usage (from packages/glyph_core):
///   cp ~/.local/share/com.example.glyph/glyph.sqlite /tmp/audit.sqlite
///   dart run tool/audit_schedule.dart /tmp/audit.sqlite
library;

import 'dart:io';

import 'package:glyph_core/glyph_core.dart';
import 'package:glyph_core/glyph_core_infra.dart';
import 'package:sqlite3/sqlite3.dart';

Future<void> main(List<String> args) async {
  if (args.isEmpty) {
    stderr.writeln('usage: dart run tool/audit_schedule.dart <dbCopy>');
    exitCode = 64;
    return;
  }
  final path = args[0];
  final backend = openGlyphBackend(path);

  stdout.writeln('=== deck summaries (before) ===');
  for (final s in (await backend.listDecks()).items) {
    stdout.writeln('${s.deck.name}: total=${s.totalCount} '
        'new=${s.newCount} due=${s.dueCount}');
  }

  final decks = (await backend.listDecks()).items;
  final capitals = decks.firstWhere((s) => s.deck.name == 'World Capitals');
  final deckId = capitals.deck.id;

  final due = await backend.listDueCards(deckId);
  stdout.writeln('\n=== World Capitals due snapshot: ${due.totalItems} ===');

  // Pass the first 10, fail the next 10.
  stdout.writeln('\n=== grading: 10 pass, 10 fail ===');
  for (var i = 0; i < 20; i++) {
    final card = due.items[i].card;
    final grade = i < 10 ? ReviewGrade.pass : ReviewGrade.fail;
    final result = await backend.reviewCard(card.id, grade);
    stdout.writeln(
      'card ${card.id} ${grade.name}: scheduled=${result.scheduledDays.toStringAsFixed(4)}d '
      'S=${result.card.stability.toStringAsFixed(4)} '
      'D=${result.card.difficulty.toStringAsFixed(4)} '
      'reps=${result.card.reps} lapses=${result.card.lapses}',
    );
  }

  final remaining = await backend.listDueCards(deckId);
  stdout.writeln('\ndue after grading 20: ${remaining.totalItems} (expect 30)');

  // Simulate "tomorrow": the 10 failed cards become due again.
  final raw = sqlite3.open(path);
  raw.execute('UPDATE cards SET due = 0 WHERE lapses > 0');
  raw.dispose();

  final nextDay = await backend.listDueCards(deckId);
  stdout.writeln('\n=== next day: failed cards due again: ${nextDay.totalItems} ===');
  for (final item in nextDay.items) {
    final result = await backend.reviewCard(item.card.id, ReviewGrade.pass);
    stdout.writeln(
      'card ${item.card.id} pass-after-fail: scheduled=${result.scheduledDays.toStringAsFixed(4)}d '
      'S=${result.card.stability.toStringAsFixed(4)} '
      'D=${result.card.difficulty.toStringAsFixed(4)} '
      'reps=${result.card.reps} lapses=${result.card.lapses}',
    );
  }

  // Raw schedule dump for the audited cards.
  final check = sqlite3.open(path);
  stdout.writeln('\n=== raw schedule (cards with reps > 0) ===');
  final rows = check.select('''
    SELECT id, reps, lapses,
           ROUND(stability, 4), ROUND(difficulty, 4),
           ROUND((due - last_review) / 86400.0, 4) AS interval_days
    FROM cards WHERE reps > 0 ORDER BY id
  ''');
  for (final row in rows) {
    stdout.writeln(row.values.join(' | '));
  }
  check.dispose();

  stdout.writeln('\n=== deck summaries (after) ===');
  for (final s in (await backend.listDecks()).items) {
    stdout.writeln('${s.deck.name}: total=${s.totalCount} '
        'new=${s.newCount} due=${s.dueCount}');
  }

  await backend.close();
}
