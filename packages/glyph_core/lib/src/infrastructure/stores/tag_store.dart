/// Tag CRUD and merge operations for the Drift backend.
library;

import 'package:drift/drift.dart';

import '../../application/api_failure.dart';
import '../../application/contract.dart';
import '../../domain/note.dart';
import '../database.dart' as db;
import '../query_helpers.dart';

/// Tag operations: list, create, rename, delete, merge, delete-unused.
class TagStore {
  const TagStore(this._db);

  final db.GlyphDatabase _db;

  Future<TagList> listTags() async {
    final tagRows = await (_db.select(_db.tags)
          ..orderBy([(t) => OrderingTerm.asc(t.name)]))
        .get();
    final joinRows = await _db.select(_db.noteTags).get();
    final counts = <int, int>{};
    for (final j in joinRows) {
      counts.update(j.tagId, (c) => c + 1, ifAbsent: () => 1);
    }
    final items = [
      for (final t in tagRows)
        TagInfo(id: t.id, name: t.name, noteCount: counts[t.id] ?? 0),
    ];
    return TagList(items: items, totalItems: items.length);
  }

  Future<TagInfo> renameTag(int tagId, String newName) async {
    final name = _validateName(newName);
    final row = await (_db.select(_db.tags)..where((t) => t.id.equals(tagId)))
        .getSingleOrNull();
    if (row == null) {
      throw ApiFailure(404, 'Tag $tagId not found', field: 'tagId');
    }
    final conflict = await (_db.select(_db.tags)
          ..where((t) => t.name.lower().equals(name.toLowerCase()) &
              t.id.equals(tagId).not()))
        .getSingleOrNull();
    if (conflict != null) {
      throw ApiFailure(409, 'A tag named "$name" already exists',
          field: 'name');
    }
    await (_db.update(_db.tags)..where((t) => t.id.equals(tagId)))
        .write(db.TagsCompanion(name: Value(name)));
    final joins = await (_db.select(_db.noteTags)
          ..where((t) => t.tagId.equals(tagId)))
        .get();
    return TagInfo(id: tagId, name: name, noteCount: joins.length);
  }

  Future<TagInfo> createTag(String rawName) async {
    final name = _validateName(rawName);
    final conflict = await (_db.select(_db.tags)
          ..where((t) => t.name.lower().equals(name.toLowerCase())))
        .getSingleOrNull();
    if (conflict != null) {
      throw ApiFailure(409, 'A tag named "$name" already exists',
          field: 'name');
    }
    try {
      final id = await _db.into(_db.tags).insert(
            db.TagsCompanion.insert(name: name),
          );
      return TagInfo(id: id, name: name, noteCount: 0);
    } on Object catch (e) {
      // Race-safe: the unique index is the final arbiter.
      if (isUniqueViolation(e)) {
        throw ApiFailure(409, 'A tag named "$name" already exists',
            field: 'name');
      }
      rethrow;
    }
  }

  Future<void> deleteTag(int tagId) async {
    await _db.transaction(() async {
      final row = await (_db.select(_db.tags)
            ..where((t) => t.id.equals(tagId)))
          .getSingleOrNull();
      if (row == null) {
        throw ApiFailure(404, 'Tag $tagId not found', field: 'tagId');
      }
      await (_db.delete(_db.noteTags)
            ..where((t) => t.tagId.equals(tagId)))
          .go();
      await (_db.delete(_db.tags)..where((t) => t.id.equals(tagId))).go();
    });
  }

  Future<void> mergeTags(int sourceTagId, int targetTagId) async {
    if (sourceTagId == targetTagId) return;
    await _db.transaction(() async {
      final source = await (_db.select(_db.tags)
            ..where((t) => t.id.equals(sourceTagId)))
          .getSingleOrNull();
      final target = await (_db.select(_db.tags)
            ..where((t) => t.id.equals(targetTagId)))
          .getSingleOrNull();
      if (source == null) {
        throw ApiFailure(404, 'Tag $sourceTagId not found', field: 'tagId');
      }
      if (target == null) {
        throw ApiFailure(404, 'Tag $targetTagId not found', field: 'tagId');
      }
      // Move every join to the target (INSERT OR IGNORE dedupes notes
      // that already carry the target tag), then delete the source.
      final joins = await (_db.select(_db.noteTags)
            ..where((t) => t.tagId.equals(sourceTagId)))
          .get();
      for (final j in joins) {
        await _db.into(_db.noteTags).insert(
              db.NoteTagsCompanion.insert(
                noteId: j.noteId,
                tagId: targetTagId,
              ),
              mode: InsertMode.insertOrIgnore,
            );
      }
      await (_db.delete(_db.noteTags)
            ..where((t) => t.tagId.equals(sourceTagId)))
          .go();
      await (_db.delete(_db.tags)..where((t) => t.id.equals(sourceTagId)))
          .go();
    });
  }

  Future<int> deleteUnusedTags() async {
    return _db.transaction(() async {
      final joinRows = await _db.select(_db.noteTags).get();
      final used = {for (final j in joinRows) j.tagId};
      final all = await _db.select(_db.tags).get();
      var deleted = 0;
      for (final t in all) {
        if (!used.contains(t.id)) {
          await (_db.delete(_db.tags)..where((x) => x.id.equals(t.id))).go();
          deleted++;
        }
      }
      return deleted;
    });
  }

  static String _validateName(String rawName) {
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
    return name;
  }
}
