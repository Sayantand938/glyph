import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

/// End-to-end tests of the headless CLI (bin/glyph.dart), run as real
/// subprocesses against a temp database — the same way a user or CI
/// script would invoke it.
///
/// The CLI is compiled to a native executable ONCE per file
/// (setUpAll): JIT-compiling from source on every invocation takes
/// ~25s under load, which would make this suite take minutes. The
/// compiled binary starts in milliseconds and is also the artifact a
/// user would actually distribute.
void main() {
  late Directory dir;
  late String exe;
  late String db;

  setUpAll(() async {
    dir = await Directory.systemTemp.createTemp('glyph_cli');
    exe = '${dir.path}/glyph_cli';
    final result = await Process.run(
      Platform.resolvedExecutable,
      ['compile', 'exe', 'bin/glyph.dart', '-o', exe],
      workingDirectory: Directory.current.path,
    );
    if (result.exitCode != 0) {
      throw StateError('CLI compile failed:\n${result.stderr}');
    }
  });

  tearDownAll(() => dir.delete(recursive: true));

  setUp(() {
    // Fresh database per test.
    db = '${dir.path}/test_${DateTime.now().microsecondsSinceEpoch}.sqlite';
  });

  Future<ProcessResult> glyph(List<String> args) => Process.run(
        exe,
        ['--db', db, ...args],
      );

  test('full workflow: deck → note → study → review → export', () async {
    var r = await glyph(['decks', 'create', 'Spanish']);
    expect(r.exitCode, 0, reason: r.stderr as String);
    expect(r.stdout, contains('created deck 1: Spanish'));

    r = await glyph([
      'notes', 'add',
      '--deck', 'Spanish',
      '--question', 'How do you say hello?',
      '--option1', 'Hola',
      '--option2', 'Adios',
      '--option3', 'Gracias',
      '--option4', 'Por favor',
      '--answer', '1',
      '--tags', 'spanish, basics',
    ]);
    expect(r.exitCode, 0, reason: r.stderr as String);

    r = await glyph(['study', 'list', '--deck', '1']);
    expect(r.exitCode, 0, reason: r.stderr as String);
    expect(r.stdout, contains('card=1'));
    expect(r.stdout, contains('1 due'));

    r = await glyph(['review', '1', 'pass']);
    expect(r.exitCode, 0, reason: r.stderr as String);
    expect(r.stdout, contains('reviewed card 1: pass'));

    // A passed card is scheduled out — no longer due.
    r = await glyph(['study', 'list', '--deck', '1']);
    expect(r.stdout, contains('0 due'));

    r = await glyph(['browse', 'hello']);
    expect(r.exitCode, 0, reason: r.stderr as String);
    expect(r.stdout, contains('How do you say hello?'));

    r = await glyph(['tags']);
    expect(r.stdout, contains('spanish'));

    r = await glyph(['stats']);
    expect(r.stdout, contains('reviews: 1 / 10000'));

    final out = '${dir.path}/export.json';
    r = await glyph(['export', '--out', out]);
    expect(r.exitCode, 0, reason: r.stderr as String);
    final json = jsonDecode(File(out).readAsStringSync());
    expect(json['decks'], hasLength(1));
    expect(json['notes'], hasLength(1));
    expect(json['cards'], hasLength(1));
    expect(json['reviews']['count'], 1);
    expect(json['fsrs']['weights'], hasLength(34));
    expect(json['fsrs']['optimized'], false);
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('backend refusal exits 2 with the message on stderr', () async {
    await glyph(['decks', 'create', 'Spanish']);
    final r = await glyph([
      'notes', 'add',
      '--deck', 'Spanish',
      '--question', 'Q',
      '--option1', 'a',
      '--option2', 'b',
      '--option3', 'c',
      '--option4', 'd',
      '--answer', '9',
    ]);
    expect(r.exitCode, 2);
    expect(r.stderr, contains('Answer must be between 1 and 4'));
  });

  test('usage errors exit 1', () async {
    var r = await glyph(['review', '1', 'maybe']);
    expect(r.exitCode, 1);
    expect(r.stderr, contains('pass|fail'));

    r = await glyph(['notes', 'list', '--deck', 'Nope']);
    expect(r.exitCode, 1);
    expect(r.stderr, contains('no deck named'));

    r = await glyph(['badcommand']);
    expect(r.exitCode, 1);
    expect(r.stderr, contains('unknown command'));
  });
}
