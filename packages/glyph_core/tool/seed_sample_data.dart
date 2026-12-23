/// Seeds the four sample decks (50 notes each) into a Glyph database
/// through the public [GlyphBackend] contract — the same path the UI
/// uses, so validation, normalization and card generation all apply.
///
/// Usage (from packages/glyph_core):
///   dart run tool/seed_sample_data.dart [dbPath]
///
/// Defaults to the live Linux app database. Safe to re-run: existing
/// decks are skipped (409 Conflict from the contract).
library;

import 'dart:io';

import 'package:glyph_core/glyph_core.dart';
import 'package:glyph_core/glyph_core_infra.dart';

import 'data/capitals.dart';
import 'data/cricket.dart';
import 'data/currencies.dart';
import 'data/football.dart';
import 'data/sample_fact.dart';

Future<void> main(List<String> args) async {
  final home = Platform.environment['HOME'] ?? '';
  final path = args.isNotEmpty
      ? args[0]
      : '$home/.local/share/com.example.glyph/glyph.sqlite';

  final decks = [
    ('World Capitals', capitalsFacts),
    ('World Currencies', currenciesFacts),
    ('Football GK', footballFacts),
    ('Cricket GK', cricketFacts),
  ];

  final backend = openGlyphBackend(path);
  try {
    for (final (name, facts) in decks) {
      if (facts.length != 50) {
        throw StateError('$name has ${facts.length} facts, expected 50');
      }
      final Deck deck;
      try {
        deck = await backend.createDeck(name);
      } on ApiFailure catch (e) {
        if (e.statusCode == 409) {
          final existing = await backend.getDeck(
            (await backend.listDecks())
                .items
                .firstWhere((s) => s.deck.name == name)
                .deck
                .id,
          );
          stdout.writeln(
            'SKIP "$name" — already exists with ${existing.noteCount} notes',
          );
          continue;
        }
        rethrow;
      }
      for (var i = 0; i < facts.length; i++) {
        await backend.createNote(deck.id, buildInput(facts, i));
      }
      final detail = await backend.getDeck(deck.id);
      stdout.writeln(
        'OK "$name": ${detail.noteCount} notes, ${detail.cardCount} cards',
      );
    }
  } finally {
    await backend.close();
  }
}

/// Builds the strict [NoteInput] for fact [i].
///
/// Distractors are three other facts' correct answers, picked
/// deterministically from the deck's answer pool (so options are
/// plausible and the seed is reproducible). The correct answer's
/// position rotates through 1-4 so the answer key is balanced.
NoteInput buildInput(List<SampleFact> facts, int i) {
  final fact = facts[i];
  final pool = facts
      .map((f) => f.correct)
      .toSet()
      .where((answer) => answer != fact.correct)
      .toList();
  if (pool.length < 3) {
    throw StateError('answer pool too small for: ${fact.question}');
  }
  final distractors = [
    pool[(i * 3) % pool.length],
    pool[(i * 3 + 1) % pool.length],
    pool[(i * 3 + 2) % pool.length],
  ];
  final position = i % 4;
  final options = List<String>.of(distractors)
    ..insert(position, fact.correct);
  return NoteInput(
    question: fact.question,
    option1: options[0],
    option2: options[1],
    option3: options[2],
    option4: options[3],
    answer: position + 1,
    explanation: fact.explanation,
    tags: fact.tags,
  );
}
