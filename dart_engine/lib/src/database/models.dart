part of 'database.dart';

/// A deck paired with its note count and FSRS state counts — used in the deck list UI.
class DeckWithCount {
  final Deck deck;
  final int noteCount;
  final int newCount;
  final int dueCount;

  const DeckWithCount({
    required this.deck,
    required this.noteCount,
    this.newCount = 0,
    this.dueCount = 0,
  });
}

/// Study statistics for a deck.
class DeckStudyStats {
  final int total;
  final int newCount;
  final int dueCount;

  const DeckStudyStats({
    required this.total,
    required this.newCount,
    required this.dueCount,
  });
}

/// Detailed statistics for a deck — used by the deck info screen.
class DeckDetailedStats {
  final int total;
  final int newCount;
  final int learningCount;
  final int reviewCount;
  final int dueCount;
  final int totalReviews;
  final double retentionRate;
  final double avgStability;
  final Map<String, int> reviewsPerDay; // ISO date → count (last 30 days)
  final Map<String, int> dueForecast; // ISO date → count (next 7 days)

  const DeckDetailedStats({
    required this.total,
    required this.newCount,
    required this.learningCount,
    required this.reviewCount,
    required this.dueCount,
    required this.totalReviews,
    required this.retentionRate,
    required this.avgStability,
    required this.reviewsPerDay,
    required this.dueForecast,
  });
}

/// Result of reviewing a single card.
class ReviewResult {
  final int noteId;
  final bool correct;
  final int correctAnswer;
  final int selectedOption;
  final int rating; // 1=again, 3=good
  final DateTime newDue;
  final int newState;
  final double? stability;
  final double? difficulty;
  final String? explanation;

  const ReviewResult({
    required this.noteId,
    required this.correct,
    required this.correctAnswer,
    required this.selectedOption,
    required this.rating,
    required this.newDue,
    required this.newState,
    this.stability,
    this.difficulty,
    this.explanation,
  });
}
