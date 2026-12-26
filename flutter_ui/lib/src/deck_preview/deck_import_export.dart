import 'dart:convert';
import 'dart:io';

import 'package:dart_engine/dart_engine.dart';
import 'package:file_selector/file_selector.dart';

import '../database_provider.dart';

/// Result of an import/export operation.
class ImportExportResult {
  final String message;
  final bool isError;

  const ImportExportResult(this.message, {this.isError = false});
}

/// Export deck notes + FSRS state + review logs as JSON file.
Future<ImportExportResult> exportDeckToJson(Deck deck) async {
  try {
    final db = await DatabaseProvider.instance;
    final notes = await db.getNotesForDeck(deck.id);
    final logs = await db.getReviewLogsForDeck(deck.id);

    final exportData = {
      'deck': deck.name,
      'version': 2,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'notes': notes.map((n) => {
        'id': n.id,
        'question': n.question,
        'option1': n.option1,
        'option2': n.option2,
        'option3': n.option3,
        'option4': n.option4,
        'answer': n.answer,
        'explanation': n.explanation,
        'tags': n.tags,
        'fsrsState': n.fsrsState,
        'fsrsStep': n.fsrsStep,
        'fsrsStability': n.fsrsStability,
        'fsrsDifficulty': n.fsrsDifficulty,
        'fsrsDue': n.fsrsDue.toIso8601String(),
        'fsrsLastReview': n.fsrsLastReview?.toIso8601String(),
      }).toList(),
      'reviewLogs': logs.map((log) => {
        'noteId': log.noteId,
        'rating': log.rating,
        'reviewedAt': log.reviewedAt.toIso8601String(),
        'reviewDurationMs': log.reviewDurationMs,
        'stateBefore': log.stateBefore,
        'stateAfter': log.stateAfter,
      }).toList(),
    };

    final jsonStr = const JsonEncoder.withIndent('  ').convert(exportData);
    final fileName = '${deck.name.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_').toLowerCase()}.json';

    final location = await getSaveLocation(
      suggestedName: fileName,
      acceptedTypeGroups: [XTypeGroup(label: 'JSON', extensions: ['json'])],
    );
    if (location == null) {
      return const ImportExportResult('', isError: false); // cancelled
    }

    await File(location.path).writeAsString(jsonStr);
    return ImportExportResult('Exported ${notes.length} notes · ${logs.length} logs');
  } catch (e) {
    return ImportExportResult('Export failed: $e', isError: true);
  }
}

/// Import deck from JSON: dedupe notes, remap IDs, restore FSRS + logs.
Future<ImportExportResult> importDeckFromJson(Deck deck) async {
  try {
    final file = await openFile(
      acceptedTypeGroups: [XTypeGroup(label: 'JSON', extensions: ['json'])],
    );
    if (file == null) {
      return const ImportExportResult('', isError: false); // cancelled
    }

    final text = await file.readAsString();
    final data = jsonDecode(text) as Map<String, dynamic>;

    final notes = (data['notes'] as List<dynamic>?) ?? [];
    final reviewLogs = (data['reviewLogs'] as List<dynamic>?) ?? [];
    final isV2 = (data['version'] as int? ?? 1) >= 2;

    final db = await DatabaseProvider.instance;
    final existing = await db.getNotesForDeck(deck.id);
    final existingByQuestion = <String, Note>{
      for (final n in existing) n.question.trim().toLowerCase(): n,
    };

    // Pass 1: Import notes, build { originalId → newId } map
    final idMap = <int, int>{};
    var imported = 0, skipped = 0, failed = 0;

    for (final raw in notes) {
      final note = raw as Map<String, dynamic>;
      final question = note['question'] as String?;
      final option1 = note['option1'] as String?;
      final option2 = note['option2'] as String?;
      final option3 = note['option3'] as String?;
      final option4 = note['option4'] as String?;
      final answer = note['answer'] as int?;

      if (question == null || option1 == null || option2 == null ||
          option3 == null || option4 == null || answer == null ||
          answer < 1 || answer > 4) {
        failed++;
        continue;
      }

      final key = question.trim().toLowerCase();
      final originalId = note['id'] as int?;

      if (existingByQuestion.containsKey(key)) {
        final existingNote = existingByQuestion[key]!;
        if (originalId != null) idMap[originalId] = existingNote.id;
        skipped++;
        continue;
      }

      try {
        final newId = await db.createNote(
          deck.id,
          question: question,
          option1: option1,
          option2: option2,
          option3: option3,
          option4: option4,
          answer: answer,
          explanation: note['explanation'] as String?,
          tags: note['tags'] as String?,
        );
        if (originalId != null) idMap[originalId] = newId;
        imported++;
      } catch (_) {
        failed++;
      }
    }

    // Pass 2: Restore FSRS state (v2 only)
    var fsrsRestored = 0;
    if (isV2) {
      for (final raw in notes) {
        final note = raw as Map<String, dynamic>;
        final originalId = note['id'] as int?;
        if (originalId == null) continue;
        final newId = idMap[originalId];
        if (newId == null) continue;
        if (note['fsrsLastReview'] == null) continue;

        try {
          await db.restoreNoteFsrsState(
            newId,
            fsrsState: note['fsrsState'] as int? ?? 1,
            fsrsStep: note['fsrsStep'] as int?,
            fsrsStability: (note['fsrsStability'] as num?)?.toDouble(),
            fsrsDifficulty: (note['fsrsDifficulty'] as num?)?.toDouble(),
            fsrsDue: DateTime.parse(note['fsrsDue'] as String),
            fsrsLastReview: note['fsrsLastReview'] != null
                ? DateTime.parse(note['fsrsLastReview'] as String)
                : null,
          );
          fsrsRestored++;
        } catch (_) {}
      }
    }

    // Pass 3: Import review logs with remapped note IDs
    var logsImported = 0;
    for (final raw in reviewLogs) {
      final log = raw as Map<String, dynamic>;
      final originalNoteId = log['noteId'] as int?;
      if (originalNoteId == null) continue;
      final newNoteId = idMap[originalNoteId];
      if (newNoteId == null) continue;

      try {
        await db.insertReviewLog(
          noteId: newNoteId,
          rating: log['rating'] as int,
          reviewedAt: DateTime.parse(log['reviewedAt'] as String),
          reviewDurationMs: log['reviewDurationMs'] as int?,
          stateBefore: log['stateBefore'] as int,
          stateAfter: log['stateAfter'] as int,
        );
        logsImported++;
      } catch (_) {}
    }

    final parts = [
      'Imported $imported',
      'Skipped $skipped (dup)',
      if (failed > 0) 'Failed $failed',
      if (fsrsRestored > 0) 'FSRS $fsrsRestored',
      if (logsImported > 0) 'Logs $logsImported',
    ];
    return ImportExportResult(parts.join(' · '));
  } catch (e) {
    return ImportExportResult('Import failed: $e', isError: true);
  }
}
