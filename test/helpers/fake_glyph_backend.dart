import 'package:glyph_core/glyph_core.dart';

/// Fake implementing the same contract the real Drift backend provides.
/// UI tests assert behaviour through this fake only — core rules are
/// tested in packages/glyph_core, not re-tested here.
///
/// The fake mirrors the real backend's data model: explicit tag and
/// note-tag tables (v6), per-card suspended/flag state, and the 1:1
/// note:card rule (card id == note id).
class FakeGlyphBackend implements GlyphBackend {
  final List<Deck> decks = [];
  final List<Note> notes = [];
  final List<String> createdNames = [];
  final List<(int cardId, ReviewGrade grade)> grades = [];
  final Set<int> _reviewedCardIds = {};
  ApiFailure? failureToThrow;

  /// Test override for [StudyList.nextDueAt] — the fake does not track
  /// scheduled due dates per card, so tests set this explicitly.
  DateTime? nextDueAtOverride;

  // v6 state, mirroring the real schema.
  final List<({int id, String name})> tags = [];
  final List<({int noteId, int tagId})> noteTags = [];
  final Map<int, bool> suspendedCards = {};
  final Map<int, CardFlag> cardFlags = {};

  /// Per-card scheduling state, mirroring the real backend's cards
  /// table: unreviewed cards are derived via [_newCard], reviewed
  /// cards are stored here by [reviewCard].
  final Map<int, Card> cardStates = {};
  int _nextTagId = 1;

  @override
  Limits get limits => Limits(
    deckNameMaxLength: 80,
    noteFieldMaxLength: 1000,
    noteTagsMaxLength: 200,
    answerOptionCount: 4,
    desiredRetention: 0.9,
    minIntervalDays: 1,
    leechLimit: 8,
    fsrsOptimizationMinReviews: optimizationThreshold,
  );

  /// Test seam: the fake gates optimization on this threshold instead
  /// of the production 10,000 so UI tests can exercise the flow with
  /// a handful of seeded reviews.
  int optimizationThreshold = 10000;

  /// Review history, mirroring the real backend's ReviewLog table.
  final List<ReviewRecord> reviewLog = [];

  /// Stored optimized weights (null = FSRS-7 defaults in use).
  List<double>? storedWeights;

  @override
  Future<Deck> createDeck(String name) async {
    final failure = failureToThrow;
    if (failure != null) throw failure;
    createdNames.add(name);
    final deck = Deck(
      id: decks.length + 1,
      name: name,
      createdAt: DateTime.now().toUtc(),
    );
    decks.add(deck);
    return deck;
  }

  @override
  Future<Deck> renameDeck(int deckId, String name) async {
    final failure = failureToThrow;
    if (failure != null) throw failure;
    final index = decks.indexWhere((d) => d.id == deckId);
    if (index == -1) {
      throw ApiFailure(404, 'Deck $deckId not found', field: 'deckId');
    }
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const ApiFailure(400, 'Deck name is required', field: 'name');
    }
    if (decks.any((d) => d.id != deckId && d.name == trimmed)) {
      throw ApiFailure(409, 'A deck named "$trimmed" already exists',
          field: 'name');
    }
    final updated = Deck(
      id: deckId,
      name: trimmed,
      createdAt: decks[index].createdAt,
    );
    decks[index] = updated;
    return updated;
  }

  @override
  Future<void> deleteDeck(int deckId) async {
    final failure = failureToThrow;
    if (failure != null) throw failure;
    if (decks.every((d) => d.id != deckId)) {
      throw ApiFailure(404, 'Deck $deckId not found', field: 'deckId');
    }
    final noteIds = notes.where((n) => n.deckId == deckId).map((n) => n.id).toSet();
    final cardIds = noteIds; // 1:1 note:card in the fake
    decks.removeWhere((d) => d.id == deckId);
    notes.removeWhere((n) => n.deckId == deckId);
    noteTags.removeWhere((j) => noteIds.contains(j.noteId));
    reviewLog.removeWhere((r) => cardIds.contains(r.cardId));
    suspendedCards.removeWhere((id, _) => cardIds.contains(id));
    cardFlags.removeWhere((id, _) => cardIds.contains(id));
    cardStates.removeWhere((id, _) => cardIds.contains(id));
    _reviewedCardIds.removeAll(cardIds);
  }

  @override
  Future<DeckList> listDecks() async {
    // The fake mirrors the backend's 1:1 note:card rule: card id ==
    // note id. Graded cards are scheduled a day out, so due is always
    // 0 here — due-count math is proven in glyph_core's tests.
    // Learned mirrors the real backend: cards whose phase classifies
    // as review (graduated). The fake stores stability 1 on review,
    // which meets CardRules.minIntervalDays, so any passed card counts.
    final lastRating = _lastRatingByCard();
    final items = [
      for (final d in decks)
        DeckSummary(
          deck: d,
          totalCount: notes.where((n) => n.deckId == d.id).length,
          newCount: notes
              .where(
                (n) =>
                    n.deckId == d.id && !_reviewedCardIds.contains(n.id),
              )
              .length,
          dueCount: 0,
          learnedCount: notes
              .where((n) => n.deckId == d.id)
              .where((n) {
                final card = cardStates[n.id] ?? _newCard(n);
                return classifyCardPhase(
                      card,
                      lastGradeFail: lastRating[n.id] == 1,
                    ) ==
                    CardPhase.review;
              })
              .length,
        ),
    ];
    return DeckList(items: items, totalItems: items.length);
  }

  /// Latest grade per card from the review log. The list is in
  /// insertion order, so the last row per card is its latest grade —
  /// this also breaks same-millisecond ties the way the real backend's
  /// id comparison breaks same-second ties.
  Map<int, int> _lastRatingByCard() {
    final lastRatingByCard = <int, int>{};
    for (final r in reviewLog) {
      lastRatingByCard[r.cardId] = r.rating;
    }
    return lastRatingByCard;
  }

  @override
  Future<DeckDetail> getDeck(int deckId) async {
    final deck = decks.where((d) => d.id == deckId).firstOrNull;
    if (deck == null) {
      throw const ApiFailure(404, 'Deck not found', field: 'deckId');
    }
    final deckNotes = notes.where((n) => n.deckId == deckId).toList();
    // The fake mirrors the backend's current 1:1 note:card rule.
    return DeckDetail(
      deck: deck,
      noteCount: deckNotes.length,
      cardCount: deckNotes.length,
    );
  }

  @override
  Future<NoteList> listNotes(int deckId) async {
    final items = notes.where((n) => n.deckId == deckId).toList();
    return NoteList(items: items, totalItems: items.length);
  }

  @override
  Future<Note> createNote(int deckId, NoteInput input) async {
    final failure = failureToThrow;
    if (failure != null) throw failure;
    if (decks.every((d) => d.id != deckId)) {
      throw const ApiFailure(404, 'Deck not found', field: 'deckId');
    }
    final note = Note(
      id: notes.length + 1,
      deckId: deckId,
      question: input.question,
      option1: input.option1,
      option2: input.option2,
      option3: input.option3,
      option4: input.option4,
      answer: input.answer,
      explanation: input.explanation,
      tags: splitTags(input.tags).join(','),
      createdAt: DateTime.now().toUtc(),
    );
    notes.add(note);
    _writeNoteTags(note.id, input.tags);
    return note;
  }

  @override
  Future<Note> updateNote(int noteId, NoteInput input) async {
    final failure = failureToThrow;
    if (failure != null) throw failure;
    final index = notes.indexWhere((n) => n.id == noteId);
    if (index == -1) {
      throw const ApiFailure(404, 'Note not found', field: 'noteId');
    }
    final existing = notes[index];
    final updated = Note(
      id: existing.id,
      deckId: existing.deckId,
      question: input.question,
      option1: input.option1,
      option2: input.option2,
      option3: input.option3,
      option4: input.option4,
      answer: input.answer,
      explanation: input.explanation,
      tags: splitTags(input.tags).join(','),
      createdAt: existing.createdAt,
    );
    notes[index] = updated;
    _writeNoteTags(noteId, input.tags);
    return updated;
  }

  @override
  Future<void> deleteNote(int noteId) async {
    final failure = failureToThrow;
    if (failure != null) throw failure;
    if (notes.every((n) => n.id != noteId)) {
      throw ApiFailure(404, 'Note $noteId not found', field: 'noteId');
    }
    notes.removeWhere((n) => n.id == noteId);
    noteTags.removeWhere((j) => j.noteId == noteId);
    // 1:1 note:card in the fake — card id == note id.
    reviewLog.removeWhere((r) => r.cardId == noteId);
    suspendedCards.remove(noteId);
    cardFlags.remove(noteId);
    cardStates.remove(noteId);
    _reviewedCardIds.remove(noteId);
  }

  @override
  Future<BrowseList> searchNotes(
    String query, {
    String? tag,
    CardFlag? flag,
  }) async {
    final failure = failureToThrow;
    if (failure != null) throw failure;
    // Mirror the real backend: the DSL executes behind the contract.
    QueryNode? ast;
    try {
      ast = parseQuery(query);
    } on FormatException catch (e) {
      throw ApiFailure(400, e.message);
    }
    final deckNames = {for (final d in decks) d.id: d.name};

    Set<int>? tagNoteIds;
    if (tag != null && tag.trim().isNotEmpty) {
      final tagRow = tags
          .where((t) => t.name.toLowerCase() == tag.trim().toLowerCase())
          .firstOrNull;
      if (tagRow == null) {
        return const BrowseList(items: [], totalItems: 0);
      }
      tagNoteIds = {
        for (final j in noteTags)
          if (j.tagId == tagRow.id) j.noteId,
      };
    }

    final items = <BrowseNote>[];
    for (final n in notes) {
      if (tagNoteIds != null && !tagNoteIds.contains(n.id)) continue;
      final deckName = deckNames[n.deckId] ?? '';
      final cardFlag = cardFlags[n.id] ?? CardFlag.none;
      if (flag != null && cardFlag != flag) continue;
      final card = cardStates[n.id] ?? _newCard(n);
      final browseNote = BrowseNote(
        note: n,
        deckName: deckName,
        cardId: n.id, // 1:1 rule: card id == note id
        suspended: suspendedCards[n.id] ?? false,
        flag: cardFlag,
        reps: card.reps,
        lapses: card.lapses,
        due: card.due,
      );
      if (!evaluateQuery(ast, browseNote)) continue;
      items.add(browseNote);
    }
    return BrowseList(items: items, totalItems: items.length);
  }

  @override
  Future<TagList> listTags() async {
    final sorted = [...tags]..sort((a, b) => a.name.compareTo(b.name));
    final items = [
      for (final t in sorted)
        TagInfo(
          id: t.id,
          name: t.name,
          noteCount: noteTags.where((j) => j.tagId == t.id).length,
        ),
    ];
    return TagList(items: items, totalItems: items.length);
  }

  @override
  Future<TagInfo> renameTag(int tagId, String newName) async {
    final failure = failureToThrow;
    if (failure != null) throw failure;
    final name = newName.trim();
    if (name.isEmpty) {
      throw const ApiFailure(400, 'Tag name is required', field: 'name');
    }
    final index = tags.indexWhere((t) => t.id == tagId);
    if (index == -1) {
      throw const ApiFailure(404, 'Tag not found', field: 'tagId');
    }
    if (tags.any(
      (t) => t.id != tagId && t.name.toLowerCase() == name.toLowerCase(),
    )) {
      throw ApiFailure(409, 'A tag named "$name" already exists',
          field: 'name');
    }
    tags[index] = (id: tagId, name: name);
    // Keep denormalized note tag strings in sync.
    for (var i = 0; i < notes.length; i++) {
      final noteTagsForNote = _tagNamesForNote(notes[i].id);
      if (noteTagsForNote.contains(tags[index].name)) {
        notes[i] = _withTags(notes[i], noteTagsForNote.join(','));
      }
    }
    return TagInfo(
      id: tagId,
      name: name,
      noteCount: noteTags.where((j) => j.tagId == tagId).length,
    );
  }

  @override
  Future<void> mergeTags(int sourceTagId, int targetTagId) async {
    final failure = failureToThrow;
    if (failure != null) throw failure;
    if (sourceTagId == targetTagId) return;
    if (tags.every((t) => t.id != sourceTagId) ||
        tags.every((t) => t.id != targetTagId)) {
      throw const ApiFailure(404, 'Tag not found', field: 'tagId');
    }
    for (final j in [...noteTags]) {
      if (j.tagId == sourceTagId) {
        noteTags.remove(j);
        if (noteTags.every(
          (x) => !(x.noteId == j.noteId && x.tagId == targetTagId),
        )) {
          noteTags.add((noteId: j.noteId, tagId: targetTagId));
        }
      }
    }
    tags.removeWhere((t) => t.id == sourceTagId);
    _syncAllNoteTagStrings();
  }

  @override
  Future<int> deleteUnusedTags() async {
    final failure = failureToThrow;
    if (failure != null) throw failure;
    final used = {for (final j in noteTags) j.tagId};
    final before = tags.length;
    tags.removeWhere((t) => !used.contains(t.id));
    return before - tags.length;
  }

  @override
  Future<TagInfo> createTag(String rawName) async {
    final failure = failureToThrow;
    if (failure != null) throw failure;
    final name = rawName.trim();
    if (name.isEmpty) {
      throw const ApiFailure(400, 'Tag name is required', field: 'name');
    }
    if (name.length > NoteRules.tagNameMaxLength) {
      throw ApiFailure(
        400,
        'Tag names must be at most ${NoteRules.tagNameMaxLength} characters',
        field: 'name',
      );
    }
    if (tags.any((t) => t.name.toLowerCase() == name.toLowerCase())) {
      throw ApiFailure(409, 'A tag named "$name" already exists',
          field: 'name');
    }
    final tag = (id: _nextTagId++, name: name);
    tags.add(tag);
    return TagInfo(id: tag.id, name: name, noteCount: 0);
  }

  @override
  Future<void> deleteTag(int tagId) async {
    final failure = failureToThrow;
    if (failure != null) throw failure;
    if (tags.every((t) => t.id != tagId)) {
      throw ApiFailure(404, 'Tag $tagId not found', field: 'tagId');
    }
    tags.removeWhere((t) => t.id == tagId);
    noteTags.removeWhere((j) => j.tagId == tagId);
    // Keep denormalized note tag strings in sync.
    _syncAllNoteTagStrings();
  }

  @override
  Future<void> setCardSuspended(int cardId, bool suspended) async {
    final failure = failureToThrow;
    if (failure != null) throw failure;
    if (notes.every((n) => n.id != cardId)) {
      throw const ApiFailure(404, 'Card not found', field: 'cardId');
    }
    suspendedCards[cardId] = suspended;
  }

  @override
  Future<void> setCardFlag(int cardId, CardFlag flag) async {
    final failure = failureToThrow;
    if (failure != null) throw failure;
    if (notes.every((n) => n.id != cardId)) {
      throw const ApiFailure(404, 'Card not found', field: 'cardId');
    }
    cardFlags[cardId] = flag;
  }

  @override
  Future<StudyList> listDueCards(int deckId) async {
    if (decks.every((d) => d.id != deckId)) {
      throw const ApiFailure(404, 'Deck not found', field: 'deckId');
    }
    // The fake mirrors the backend's 1:1 note:card rule: card id == note id.
    // A graded card leaves the due list, like the real backend's schedule.
    // Suspended cards are excluded like the real backend's filter.
    final items = [
      for (final n in notes.where((n) => n.deckId == deckId))
        if (!_reviewedCardIds.contains(n.id) &&
            !(suspendedCards[n.id] ?? false))
          StudyCard(card: _newCard(n), note: n),
    ];
    return StudyList(
      items: items,
      totalItems: items.length,
      nextDueAt: nextDueAtOverride,
    );
  }

  @override
  Future<ReviewResult> reviewCard(int cardId, ReviewGrade grade) async {
    final note = notes.where((n) => n.id == cardId).firstOrNull;
    if (note == null) {
      throw const ApiFailure(404, 'Card not found', field: 'cardId');
    }
    if (suspendedCards[cardId] ?? false) {
      throw ApiFailure(409, 'Card $cardId is suspended', field: 'cardId');
    }
    // Accumulate on the previous state so multi-review histories
    // classify correctly (learning vs relearning) in [getDeckStats].
    final previous = cardStates[cardId] ?? _newCard(note);
    final repsBefore = previous.reps;
    grades.add((cardId, grade));
    _reviewedCardIds.add(cardId);
    final now = DateTime.now().toUtc();
    reviewLog.add(
      ReviewRecord(
        cardId: cardId,
        rating: grade.fsrsRating,
        elapsedDays: 0,
        repsBefore: repsBefore,
        reviewedAtMs: now.millisecondsSinceEpoch,
      ),
    );
    final updated = Card(
      id: cardId,
      noteId: note.id,
      deckId: note.deckId,
      createdAt: note.createdAt,
      stability: 1,
      difficulty: 5,
      stabilityFast: 1,
      due: now.add(const Duration(days: 1)),
      reps: previous.reps + 1,
      lapses: previous.lapses + (grade == ReviewGrade.fail ? 1 : 0),
      lastReview: now,
      suspended: suspendedCards[cardId] ?? false,
      flag: cardFlags[cardId] ?? CardFlag.none,
    );
    cardStates[cardId] = updated;
    return ReviewResult(card: updated, scheduledDays: 1);
  }

  @override
  Future<DeckStatsDetail> getDeckStats(int deckId) async {
    final failure = failureToThrow;
    if (failure != null) throw failure;
    if (decks.every((d) => d.id != deckId)) {
      throw const ApiFailure(404, 'Deck not found', field: 'deckId');
    }
    final now = DateTime.now().toUtc();
    final deckNotes = notes.where((n) => n.deckId == deckId).toList();
    final cardIds = {for (final n in deckNotes) n.id};

    // Latest grade per card from the review log, like the real
    // backend's grouped max queries (see [_lastRatingByCard]).
    final lastRatingByCard = _lastRatingByCard();

    final since30 = now.subtract(const Duration(days: 30));
    final since7 = now.subtract(const Duration(days: 7));
    final recentRows = [
      for (final r in reviewLog)
        if (cardIds.contains(r.cardId) &&
            !DateTime.fromMillisecondsSinceEpoch(
              r.reviewedAtMs,
              isUtc: true,
            ).isBefore(since30))
          r,
    ];
    var reviews7 = 0;
    var passes30 = 0;
    for (final r in recentRows) {
      final at = DateTime.fromMillisecondsSinceEpoch(
        r.reviewedAtMs,
        isUtc: true,
      );
      if (!at.isBefore(since7)) reviews7++;
      if (r.rating == 3) passes30++;
    }

    final fsrs = Fsrs(storedWeights);
    var newCount = 0;
    var learningCount = 0;
    var reviewCount = 0;
    var relearningCount = 0;
    var dueTodayCount = 0;
    var suspendedCount = 0;
    var leechCount = 0;
    var reviewedCards = 0;
    var stabilitySum = 0.0;
    var difficultySum = 0.0;
    var retrievabilitySum = 0.0;
    DateTime? nextDueAt;
    final flagCounts = {for (final f in CardFlag.values) f: 0};

    for (final n in deckNotes) {
      // Scheduling state comes from the stored card; user state (flag,
      // suspension) is always read live from the maps — the stored
      // card may predate a flag/suspend call.
      final card = cardStates[n.id] ?? _newCard(n);
      final flag = cardFlags[n.id] ?? CardFlag.none;
      final suspended = suspendedCards[n.id] ?? false;
      flagCounts[flag] = (flagCounts[flag] ?? 0) + 1;
      if (suspended) suspendedCount++;
      if (card.lapses >= CardRules.leechLimit) leechCount++;

      final lastGradeFail = lastRatingByCard[card.id] == 1;
      switch (classifyCardPhase(card, lastGradeFail: lastGradeFail)) {
        case CardPhase.newCard:
          newCount++;
        case CardPhase.learning:
          learningCount++;
        case CardPhase.review:
          reviewCount++;
        case CardPhase.relearning:
          relearningCount++;
      }

      final active = !suspended && card.lapses < CardRules.leechLimit;
      if (active && !card.isNew && !card.due.isAfter(now)) dueTodayCount++;
      if (active &&
          card.due.isAfter(now) &&
          (nextDueAt == null || card.due.isBefore(nextDueAt))) {
        nextDueAt = card.due;
      }

      if (!card.isNew) {
        reviewedCards++;
        stabilitySum += card.stability;
        difficultySum += card.difficulty;
        retrievabilitySum += fsrs.currentRetrievability(
          card.memoryState,
          elapsedDays(card, now),
        );
      }
    }

    final reviews30 = recentRows.length;
    return DeckStatsDetail(
      totalNotes: deckNotes.length,
      totalCards: deckNotes.length,
      newCount: newCount,
      learningCount: learningCount,
      reviewCount: reviewCount,
      relearningCount: relearningCount,
      dueTodayCount: dueTodayCount,
      nextDueAt: nextDueAt,
      avgStability: reviewedCards == 0 ? null : stabilitySum / reviewedCards,
      avgDifficulty:
          reviewedCards == 0 ? null : difficultySum / reviewedCards,
      avgRetrievability:
          reviewedCards == 0 ? null : retrievabilitySum / reviewedCards,
      reviewsLast7Days: reviews7,
      reviewsLast30Days: reviews30,
      retentionRate: reviews30 == 0 ? null : passes30 / reviews30,
      suspendedCount: suspendedCount,
      leechCount: leechCount,
      flagCounts: flagCounts,
    );
  }

  @override
  Future<int> getReviewCount() async {
    final failure = failureToThrow;
    if (failure != null) throw failure;
    return reviewLog.length;
  }

  @override
  Future<List<double>> getFsrsWeights() async {
    final failure = failureToThrow;
    if (failure != null) throw failure;
    return storedWeights ?? List.of(fsrs7DefaultParameters);
  }

  @override
  Future<OptimizationResult> optimizeFsrs() async {
    final failure = failureToThrow;
    if (failure != null) throw failure;
    if (reviewLog.length < optimizationThreshold) {
      throw ApiFailure(
        409,
        'Need $optimizationThreshold reviews to optimize '
        '(have ${reviewLog.length})',
        field: 'reviews',
      );
    }
    // Runs the real core optimizer on the seeded history — small in
    // tests, so a few iterations suffice.
    final run = FsrsOptimizer.optimize(
      reviewLog,
      initialWeights: storedWeights,
      maxIterations: 5,
    );
    storedWeights = run.weights;
    return OptimizationResult(
      lossBefore: run.lossBefore,
      lossAfter: run.lossAfter,
      iterations: run.iterations,
      reviewCount: run.reviewCount,
      weights: run.weights,
    );
  }

  Card _newCard(Note n) => Card(
        id: n.id,
        noteId: n.id,
        deckId: n.deckId,
        createdAt: n.createdAt,
        stability: 0,
        difficulty: 0,
        stabilityFast: 0,
        due: n.createdAt,
        reps: 0,
        lapses: 0,
        lastReview: null,
        suspended: suspendedCards[n.id] ?? false,
        flag: cardFlags[n.id] ?? CardFlag.none,
      );

  // ---- tag table helpers (mirror the real backend's normalized model) --

  void _writeNoteTags(int noteId, String tagsRaw) {
    noteTags.removeWhere((j) => j.noteId == noteId);
    for (final name in splitTags(tagsRaw)) {
      var tag = tags
          .where((t) => t.name.toLowerCase() == name.toLowerCase())
          .firstOrNull;
      if (tag == null) {
        tag = (id: _nextTagId++, name: name);
        tags.add(tag);
      }
      if (noteTags.every(
        (j) => !(j.noteId == noteId && j.tagId == tag!.id),
      )) {
        noteTags.add((noteId: noteId, tagId: tag.id));
      }
    }
    _syncNoteTagString(noteId);
  }

  List<String> _tagNamesForNote(int noteId) {
    final ids = {
      for (final j in noteTags)
        if (j.noteId == noteId) j.tagId,
    };
    return [
      for (final t in tags)
        if (ids.contains(t.id)) t.name,
    ];
  }

  Note _withTags(Note note, String tags) => Note(
        id: note.id,
        deckId: note.deckId,
        question: note.question,
        option1: note.option1,
        option2: note.option2,
        option3: note.option3,
        option4: note.option4,
        answer: note.answer,
        explanation: note.explanation,
        tags: tags,
        createdAt: note.createdAt,
      );

  void _syncNoteTagString(int noteId) {
    final index = notes.indexWhere((n) => n.id == noteId);
    if (index == -1) return;
    notes[index] = _withTags(notes[index], _tagNamesForNote(noteId).join(','));
  }

  void _syncAllNoteTagStrings() {
    for (final n in [...notes]) {
      _syncNoteTagString(n.id);
    }
  }

  @override
  Future<GlyphExport> exportData() async {
    final failure = failureToThrow;
    if (failure != null) throw failure;
    return GlyphExport(
      decks: List.of(decks),
      notes: List.of(notes),
      cards: [for (final n in notes) _newCard(n)],
      reviewCount: reviewLog.length,
      fsrsWeights: storedWeights ?? List.of(fsrs7DefaultParameters),
      fsrsOptimized: storedWeights != null,
    );
  }

  @override
  Future<void> close() async {}
}
