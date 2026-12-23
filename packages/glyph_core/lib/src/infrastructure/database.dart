// Drift table definitions and database class for Glyph.
//
// Run codegen after changing tables:
//   dart run build_runner build --delete-conflicting-outputs
import 'package:drift/drift.dart';

part 'database.g.dart';

/// Decks table. `name` is unique — enforced here and surfaced as a
/// 409 Conflict by the backend.
class Decks extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(max: 200).unique()();
  DateTimeColumn get createdAt => dateTime()();
}

/// Notes table — strict multiple-choice schema:
/// question, option_1..option_4, answer (1–4), explanation.
///
/// Dart getters are camelCase; `.named(...)` pins the SQL column names
/// to the schema's snake_case (option_1 etc.).
///
/// Tags are NORMALIZED since v6: they live in [Tags]/[NoteTags] and
/// are reconstructed into comma-separated strings at read time. The
/// old denormalized `tags` column was dropped by the v6 migration.
class Notes extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get deckId => integer().references(Decks, #id)();
  TextColumn get question => text()();
  TextColumn get option1 => text().named('option_1')();
  TextColumn get option2 => text().named('option_2')();
  TextColumn get option3 => text().named('option_3')();
  TextColumn get option4 => text().named('option_4')();

  /// Which option is correct: 1–4.
  IntColumn get answer => integer()();
  TextColumn get explanation => text()();
  DateTimeColumn get createdAt => dateTime()();
}

/// Tags table (v6). Names are unique case-insensitively in practice —
/// the backend normalizes lookups; the unique index is the backstop.
class Tags extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(max: 100).unique()();
}

/// Note↔tag join table (v6).
class NoteTags extends Table {
  IntColumn get noteId => integer().references(Notes, #id)();
  IntColumn get tagId => integer().references(Tags, #id)();

  @override
  Set<Column> get primaryKey => {noteId, tagId};
}

/// Cards table. For now 1:1 with notes — the generation rule lives in
/// the backend, not here. Carries the FSRS-7 memory state and schedule:
/// a card with reps == 0 is new (never reviewed) and due immediately.
class Cards extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get noteId => integer().references(Notes, #id)();
  IntColumn get deckId => integer().references(Decks, #id)();
  DateTimeColumn get createdAt => dateTime()();

  // FSRS-7 memory state. Zero while new.
  RealColumn get stability => real()();
  RealColumn get difficulty => real()();
  RealColumn get stabilityFast => real().named('stability_fast')();

  /// When the card becomes due (unix seconds). 0 for rows migrated
  /// from v4 — those cards are due immediately.
  DateTimeColumn get due => dateTime()();

  IntColumn get reps => integer()();
  IntColumn get lapses => integer()();
  DateTimeColumn get lastReview => dateTime().named('last_review').nullable()();

  /// User suspension (v6). Suspended cards leave the due list until
  /// unsuspended. Distinct from leech filtering on [lapses].
  BoolColumn get suspended => boolean().withDefault(const Constant(false))();

  /// User flag (v6): 'none', 'red', 'yellow', 'green'. Values outside
  /// the current CardFlag set read back as 'none'.
  TextColumn get flag => text().withDefault(const Constant('none'))();
}

/// Review history (v6) — one row per grading, the training data for
/// FSRS parameter optimization. [elapsedDays] is the gap since the
/// previous review (or creation); [repsBefore] is 0 for a card's first
/// review, which tells the optimizer to initialize state from the
/// rating instead of replaying a previous state.
class ReviewLog extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get cardId => integer().references(Cards, #id)();
  IntColumn get rating => integer()();
  DateTimeColumn get reviewedAt => dateTime().named('reviewed_at')();
  RealColumn get elapsedDays => real().named('elapsed_days')();
  IntColumn get repsBefore => integer().named('reps_before')();
}

/// Key/value app settings (v6) — currently the optimized FSRS weights
/// ('fsrs_weights', JSON list) and optimization metadata.
class AppSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(tables: [Decks, Notes, Cards, Tags, NoteTags, ReviewLog, AppSettings])
class GlyphDatabase extends _$GlyphDatabase {
  GlyphDatabase(super.e);

  @override
  int get schemaVersion => 6;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (migrator, from, to) async {
          if (from < 3) {
            // The note schema was redefined (strict MCQ shape). Rebuild
            // notes + cards from scratch; decks are preserved.
            // Pre-release: any existing note data is reset by this.
            await customStatement('DROP TABLE IF EXISTS cards');
            await customStatement('DROP TABLE IF EXISTS notes');
            await migrator.createTable(notes);
            await migrator.createTable(cards);
          }
          if (from < 4) {
            // The v1 decks table predates the current declaration:
            // created_at was TEXT (ISO-8601 or digit strings) and name
            // had no UNIQUE constraint. Rebuild decks to match the
            // declared schema, converting timestamps to unix seconds.
            // Ids are preserved so notes/cards keep their links.
            // Foreign-key enforcement is off during onUpgrade — it is
            // enabled in beforeOpen, which runs after migrations.
            final rows = await customSelect(
              'SELECT id, name, created_at FROM decks',
            ).get();
            await customStatement('DROP TABLE decks');
            await migrator.createTable(decks);
            for (final row in rows) {
              final data = row.data;
              await customInsert(
                'INSERT INTO decks (id, name, created_at) VALUES (?, ?, ?)',
                variables: [
                  Variable.withInt(data['id'] as int),
                  Variable.withString(data['name'] as String),
                  Variable.withInt(
                    _legacyCreatedAtSeconds(data['created_at']),
                  ),
                ],
              );
            }
          }
          if (from >= 3 && from < 5) {
            // v5 adds the FSRS-7 scheduling columns to cards. Additive
            // ALTERs preserve existing cards; their due defaults to
            // unix epoch 0, so migrated cards are due immediately and
            // count as new (reps 0). Skipped when from < 3 because
            // that branch rebuilds cards with the current declaration.
            await customStatement(
              'ALTER TABLE cards ADD COLUMN stability REAL NOT NULL DEFAULT 0',
            );
            await customStatement(
              'ALTER TABLE cards ADD COLUMN difficulty REAL NOT NULL DEFAULT 0',
            );
            await customStatement(
              'ALTER TABLE cards ADD COLUMN stability_fast REAL NOT NULL DEFAULT 0',
            );
            await customStatement(
              'ALTER TABLE cards ADD COLUMN due INTEGER NOT NULL DEFAULT 0',
            );
            await customStatement(
              'ALTER TABLE cards ADD COLUMN reps INTEGER NOT NULL DEFAULT 0',
            );
            await customStatement(
              'ALTER TABLE cards ADD COLUMN lapses INTEGER NOT NULL DEFAULT 0',
            );
            await customStatement(
              'ALTER TABLE cards ADD COLUMN last_review INTEGER',
            );
          }
          if (from < 6) {
            // v6: normalized tags, card suspension/flags, review log.
            // Databases upgraded from < 3 were rebuilt with the CURRENT
            // table declarations (which already include these columns),
            // so each ALTER is guarded by a column-existence check.
            final cardColumns = await customSelect(
              "SELECT name FROM pragma_table_info('cards')",
            ).get();
            final cardColumnNames = {
              for (final r in cardColumns) r.data['name'] as String,
            };
            if (!cardColumnNames.contains('suspended')) {
              await customStatement(
                'ALTER TABLE cards ADD COLUMN suspended INTEGER NOT NULL DEFAULT 0',
              );
            }
            if (!cardColumnNames.contains('flag')) {
              await customStatement(
                "ALTER TABLE cards ADD COLUMN flag TEXT NOT NULL DEFAULT 'none'",
              );
            }
            await migrator.createTable(tags);
            await migrator.createTable(noteTags);
            await migrator.createTable(reviewLog);
            await migrator.createTable(appSettings);

            // Migrate the denormalized comma-separated tags column into
            // tags + note_tags rows, then drop the column. Databases
            // upgraded from < 3 were rebuilt with the current Notes
            // declaration (no tags column), so only touch databases
            // that actually have it.
            final columns = await customSelect(
              "SELECT name FROM pragma_table_info('notes')",
            ).get();
            final hasTagsColumn = columns.any(
              (r) => r.data['name'] == 'tags',
            );
            if (hasTagsColumn) {
              final rows = await customSelect('SELECT id, tags FROM notes').get();
              for (final row in rows) {
                final noteId = row.data['id'] as int;
                final raw = (row.data['tags'] as String?) ?? '';
                for (final name in raw.split(',')) {
                  final trimmed = name.trim();
                  if (trimmed.isEmpty) continue;
                  await customInsert(
                    'INSERT OR IGNORE INTO tags (name) VALUES (?)',
                    variables: [Variable.withString(trimmed)],
                  );
                  final tagRow = await customSelect(
                    'SELECT id FROM tags WHERE name = ?',
                    variables: [Variable.withString(trimmed)],
                  ).getSingle();
                  await customInsert(
                    'INSERT OR IGNORE INTO note_tags (note_id, tag_id) VALUES (?, ?)',
                    variables: [
                      Variable.withInt(noteId),
                      Variable.withInt(tagRow.data['id'] as int),
                    ],
                  );
                }
              }
              await customStatement('ALTER TABLE notes DROP COLUMN tags');
            }
          }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );

  /// Converts a legacy decks.created_at value to unix seconds. Handles
  /// the formats v1–v3 databases may contain: real integers, digit
  /// strings (integers written into a TEXT-affinity column), and
  /// ISO-8601 strings. All DateTimes are stored as unix seconds
  /// (Drift's default INTEGER mapping).
  static int _legacyCreatedAtSeconds(Object? value) {
    if (value is int) return value;
    final text = value.toString();
    final digits = int.tryParse(text);
    if (digits != null) return digits;
    return DateTime.parse(text).toUtc().millisecondsSinceEpoch ~/ 1000;
  }
}
