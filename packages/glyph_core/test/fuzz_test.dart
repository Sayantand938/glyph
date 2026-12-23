import 'dart:math' as math;

import 'package:glyph_core/glyph_core.dart';
import 'package:test/test.dart';

/// Golden vectors for the fuzz port, taken from Anki's own test suite
/// (rslib/src/scheduler/states/fuzz.rs, module `test`).
void main() {
  group('fuzzDelta', () {
    test('no fuzz below 2.5 days', () {
      expect(fuzzDelta(0.5), 0);
      expect(fuzzDelta(1.0), 0);
      expect(fuzzDelta(2.49), 0);
    });

    test('matches Anki range math', () {
      // 1 + 0.15 * (7 - 2.5)
      expect(fuzzDelta(7.0), closeTo(1.675, 1e-9));
      // 1 + 0.15 * 4.5 + 0.10 * (17 - 7)
      expect(fuzzDelta(17.0), closeTo(2.675, 1e-9));
      // 1 + 0.15 * 4.5 + 0.10 * 13 + 0.05 * (37 - 20)
      expect(fuzzDelta(37.0), closeTo(3.825, 1e-9));
      expect(fuzzDelta(2.5), 1.0);
    });
  });

  group('constrainedFuzzBounds (Anki golden vectors)', () {
    // Anki: assert_lower_middle_upper!(interval, 1, 1000, lower, mid, upper)
    // with fuzz factors 0.0 / 0.5 / 0.99 — the bounds are (lower, upper).
    test('interval 1.0 -> (1, 1)', () {
      expect(constrainedFuzzBounds(1.0, 1, 1000), (1, 1));
    });

    test('interval 2.49 -> (2, 2) — no fuzz', () {
      expect(constrainedFuzzBounds(2.49, 1, 1000), (2, 2));
    });

    test('interval 2.5 -> (2, 4)', () {
      expect(constrainedFuzzBounds(2.5, 1, 1000), (2, 4));
    });

    test('interval 7 -> (5, 9)', () {
      expect(constrainedFuzzBounds(7.0, 1, 1000), (5, 9));
    });

    test('interval 17 -> (14, 20)', () {
      expect(constrainedFuzzBounds(17.0, 1, 1000), (14, 20));
    });

    test('interval 37 -> (33, 41)', () {
      expect(constrainedFuzzBounds(37.0, 1, 1000), (33, 41));
    });

    test('clamps to the maximum', () {
      // interval clamps to 100, then bounds (93, 107) clamp to (93, 100).
      expect(constrainedFuzzBounds(101.0, 1, 100), (93, 100));
    });

    test('degenerate bound at 2 is left alone (rule applies above 2)', () {
      // Anki vector: interval 2.49 -> bounds (2, 2); the one-day-room
      // rule only applies when the degenerate bound is above 2.
      expect(constrainedFuzzBounds(2.49, 1, 1000), (2, 2));
    });
  });

  group('fuzzInterval', () {
    test('picks within bounds and is deterministic per seed', () {
      final a = fuzzInterval(4.7777247, math.Random(42));
      final b = fuzzInterval(4.7777247, math.Random(42));
      expect(a, b);
      // Bounds of the raw 4.78-day interval: delta 1.34 -> (3, 6).
      expect(a, inInclusiveRange(3, 6));
    });

    test('never fuzzes a 1-day (failed) interval', () {
      for (var seed = 0; seed < 50; seed++) {
        expect(fuzzInterval(1.0, math.Random(seed)), 1);
      }
    });

    test('spread decorrelates identical intervals', () {
      final picks = {
        for (var seed = 0; seed < 200; seed++)
          fuzzInterval(4.7777247, math.Random(seed)),
      };
      // 200 seeded picks over bounds (3,6) must cover multiple days —
      // identical intervals no longer cluster on one due date.
      expect(picks.length, greaterThan(1));
      expect(picks.every((p) => p >= 3 && p <= 6), isTrue);
    });
  });
}
