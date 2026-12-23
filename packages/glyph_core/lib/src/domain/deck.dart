/// Domain types for Glyph. Pure Dart — no `dart:io`, no Drift.
library;

/// A deck — the top-level collection entity in Glyph.
class Deck {
  const Deck({
    required this.id,
    required this.name,
    required this.createdAt,
  });

  /// Database-assigned id.
  final int id;

  /// Display name, normalized (trimmed) at creation.
  final String name;

  /// Creation timestamp (UTC).
  final DateTime createdAt;
}

/// Domain rules and limits for decks. Single source of truth for the
/// name cap — surfaced to clients through [Limits.deckNameMaxLength].
abstract final class DeckRules {
  /// Maximum deck name length, in characters.
  static const int nameMaxLength = 80;
}
