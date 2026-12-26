// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $DecksTable extends Decks with TableInfo<$DecksTable, Deck> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DecksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 200,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, createdAt, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'decks';
  @override
  VerificationContext validateIntegrity(
    Insertable<Deck> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Deck map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Deck(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $DecksTable createAlias(String alias) {
    return $DecksTable(attachedDatabase, alias);
  }
}

class Deck extends DataClass implements Insertable<Deck> {
  final int id;
  final String name;
  final DateTime createdAt;
  final DateTime updatedAt;
  const Deck({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  DecksCompanion toCompanion(bool nullToAbsent) {
    return DecksCompanion(
      id: Value(id),
      name: Value(name),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory Deck.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Deck(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  Deck copyWith({
    int? id,
    String? name,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => Deck(
    id: id ?? this.id,
    name: name ?? this.name,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Deck copyWithCompanion(DecksCompanion data) {
    return Deck(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Deck(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, createdAt, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Deck &&
          other.id == this.id &&
          other.name == this.name &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class DecksCompanion extends UpdateCompanion<Deck> {
  final Value<int> id;
  final Value<String> name;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  const DecksCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  DecksCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : name = Value(name);
  static Insertable<Deck> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  DecksCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
  }) {
    return DecksCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DecksCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $NotesTable extends Notes with TableInfo<$NotesTable, Note> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $NotesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _deckIdMeta = const VerificationMeta('deckId');
  @override
  late final GeneratedColumn<int> deckId = GeneratedColumn<int>(
    'deck_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _questionMeta = const VerificationMeta(
    'question',
  );
  @override
  late final GeneratedColumn<String> question = GeneratedColumn<String>(
    'question',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _option1Meta = const VerificationMeta(
    'option1',
  );
  @override
  late final GeneratedColumn<String> option1 = GeneratedColumn<String>(
    'option1',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _option2Meta = const VerificationMeta(
    'option2',
  );
  @override
  late final GeneratedColumn<String> option2 = GeneratedColumn<String>(
    'option2',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _option3Meta = const VerificationMeta(
    'option3',
  );
  @override
  late final GeneratedColumn<String> option3 = GeneratedColumn<String>(
    'option3',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _option4Meta = const VerificationMeta(
    'option4',
  );
  @override
  late final GeneratedColumn<String> option4 = GeneratedColumn<String>(
    'option4',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _answerMeta = const VerificationMeta('answer');
  @override
  late final GeneratedColumn<int> answer = GeneratedColumn<int>(
    'answer',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _explanationMeta = const VerificationMeta(
    'explanation',
  );
  @override
  late final GeneratedColumn<String> explanation = GeneratedColumn<String>(
    'explanation',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tagsMeta = const VerificationMeta('tags');
  @override
  late final GeneratedColumn<String> tags = GeneratedColumn<String>(
    'tags',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _contentFormatMeta = const VerificationMeta(
    'contentFormat',
  );
  @override
  late final GeneratedColumn<String> contentFormat = GeneratedColumn<String>(
    'content_format',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('markdown'),
  );
  static const VerificationMeta _imagePathMeta = const VerificationMeta(
    'imagePath',
  );
  @override
  late final GeneratedColumn<String> imagePath = GeneratedColumn<String>(
    'image_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fsrsStateMeta = const VerificationMeta(
    'fsrsState',
  );
  @override
  late final GeneratedColumn<int> fsrsState = GeneratedColumn<int>(
    'fsrs_state',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _fsrsStepMeta = const VerificationMeta(
    'fsrsStep',
  );
  @override
  late final GeneratedColumn<int> fsrsStep = GeneratedColumn<int>(
    'fsrs_step',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fsrsStabilityMeta = const VerificationMeta(
    'fsrsStability',
  );
  @override
  late final GeneratedColumn<double> fsrsStability = GeneratedColumn<double>(
    'fsrs_stability',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fsrsDifficultyMeta = const VerificationMeta(
    'fsrsDifficulty',
  );
  @override
  late final GeneratedColumn<double> fsrsDifficulty = GeneratedColumn<double>(
    'fsrs_difficulty',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fsrsDueMeta = const VerificationMeta(
    'fsrsDue',
  );
  @override
  late final GeneratedColumn<DateTime> fsrsDue = GeneratedColumn<DateTime>(
    'fsrs_due',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: Constant(DateTime.fromMillisecondsSinceEpoch(0, isUtc: true)),
  );
  static const VerificationMeta _fsrsLastReviewMeta = const VerificationMeta(
    'fsrsLastReview',
  );
  @override
  late final GeneratedColumn<DateTime> fsrsLastReview =
      GeneratedColumn<DateTime>(
        'fsrs_last_review',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    deckId,
    question,
    option1,
    option2,
    option3,
    option4,
    answer,
    explanation,
    tags,
    contentFormat,
    imagePath,
    fsrsState,
    fsrsStep,
    fsrsStability,
    fsrsDifficulty,
    fsrsDue,
    fsrsLastReview,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'notes';
  @override
  VerificationContext validateIntegrity(
    Insertable<Note> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('deck_id')) {
      context.handle(
        _deckIdMeta,
        deckId.isAcceptableOrUnknown(data['deck_id']!, _deckIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deckIdMeta);
    }
    if (data.containsKey('question')) {
      context.handle(
        _questionMeta,
        question.isAcceptableOrUnknown(data['question']!, _questionMeta),
      );
    } else if (isInserting) {
      context.missing(_questionMeta);
    }
    if (data.containsKey('option1')) {
      context.handle(
        _option1Meta,
        option1.isAcceptableOrUnknown(data['option1']!, _option1Meta),
      );
    } else if (isInserting) {
      context.missing(_option1Meta);
    }
    if (data.containsKey('option2')) {
      context.handle(
        _option2Meta,
        option2.isAcceptableOrUnknown(data['option2']!, _option2Meta),
      );
    } else if (isInserting) {
      context.missing(_option2Meta);
    }
    if (data.containsKey('option3')) {
      context.handle(
        _option3Meta,
        option3.isAcceptableOrUnknown(data['option3']!, _option3Meta),
      );
    } else if (isInserting) {
      context.missing(_option3Meta);
    }
    if (data.containsKey('option4')) {
      context.handle(
        _option4Meta,
        option4.isAcceptableOrUnknown(data['option4']!, _option4Meta),
      );
    } else if (isInserting) {
      context.missing(_option4Meta);
    }
    if (data.containsKey('answer')) {
      context.handle(
        _answerMeta,
        answer.isAcceptableOrUnknown(data['answer']!, _answerMeta),
      );
    } else if (isInserting) {
      context.missing(_answerMeta);
    }
    if (data.containsKey('explanation')) {
      context.handle(
        _explanationMeta,
        explanation.isAcceptableOrUnknown(
          data['explanation']!,
          _explanationMeta,
        ),
      );
    }
    if (data.containsKey('tags')) {
      context.handle(
        _tagsMeta,
        tags.isAcceptableOrUnknown(data['tags']!, _tagsMeta),
      );
    }
    if (data.containsKey('content_format')) {
      context.handle(
        _contentFormatMeta,
        contentFormat.isAcceptableOrUnknown(
          data['content_format']!,
          _contentFormatMeta,
        ),
      );
    }
    if (data.containsKey('image_path')) {
      context.handle(
        _imagePathMeta,
        imagePath.isAcceptableOrUnknown(data['image_path']!, _imagePathMeta),
      );
    }
    if (data.containsKey('fsrs_state')) {
      context.handle(
        _fsrsStateMeta,
        fsrsState.isAcceptableOrUnknown(data['fsrs_state']!, _fsrsStateMeta),
      );
    }
    if (data.containsKey('fsrs_step')) {
      context.handle(
        _fsrsStepMeta,
        fsrsStep.isAcceptableOrUnknown(data['fsrs_step']!, _fsrsStepMeta),
      );
    }
    if (data.containsKey('fsrs_stability')) {
      context.handle(
        _fsrsStabilityMeta,
        fsrsStability.isAcceptableOrUnknown(
          data['fsrs_stability']!,
          _fsrsStabilityMeta,
        ),
      );
    }
    if (data.containsKey('fsrs_difficulty')) {
      context.handle(
        _fsrsDifficultyMeta,
        fsrsDifficulty.isAcceptableOrUnknown(
          data['fsrs_difficulty']!,
          _fsrsDifficultyMeta,
        ),
      );
    }
    if (data.containsKey('fsrs_due')) {
      context.handle(
        _fsrsDueMeta,
        fsrsDue.isAcceptableOrUnknown(data['fsrs_due']!, _fsrsDueMeta),
      );
    }
    if (data.containsKey('fsrs_last_review')) {
      context.handle(
        _fsrsLastReviewMeta,
        fsrsLastReview.isAcceptableOrUnknown(
          data['fsrs_last_review']!,
          _fsrsLastReviewMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Note map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Note(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      deckId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}deck_id'],
      )!,
      question: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}question'],
      )!,
      option1: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}option1'],
      )!,
      option2: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}option2'],
      )!,
      option3: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}option3'],
      )!,
      option4: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}option4'],
      )!,
      answer: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}answer'],
      )!,
      explanation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}explanation'],
      ),
      tags: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tags'],
      ),
      contentFormat: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content_format'],
      )!,
      imagePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}image_path'],
      ),
      fsrsState: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}fsrs_state'],
      )!,
      fsrsStep: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}fsrs_step'],
      ),
      fsrsStability: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}fsrs_stability'],
      ),
      fsrsDifficulty: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}fsrs_difficulty'],
      ),
      fsrsDue: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fsrs_due'],
      )!,
      fsrsLastReview: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fsrs_last_review'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $NotesTable createAlias(String alias) {
    return $NotesTable(attachedDatabase, alias);
  }
}

class Note extends DataClass implements Insertable<Note> {
  final int id;

  /// Foreign key → the deck this note belongs to.
  /// Cascade delete is handled in [GlyphDatabase.deleteDeck].
  final int deckId;
  final String question;
  final String option1;
  final String option2;
  final String option3;
  final String option4;

  /// Correct answer index — must be 1, 2, 3, or 4.
  final int answer;

  /// Optional explanation shown after answering.
  final String? explanation;

  /// Optional comma-separated tags.
  final String? tags;

  /// Content format for rendering: 'plain', 'markdown' (default).
  /// Markdown supports LaTeX math via $...$ (inline) and $$...$$ (block).
  final String contentFormat;

  /// Optional image attached to the note.
  ///
  /// Stores only the RELATIVE path into the monorepo's data/media/ folder
  /// (e.g. 'media/a1b2c3.png') — the image bytes live on disk, never as
  /// blobs in the database. Null when the note has no image.
  final String? imagePath;

  /// FSRS card state: 1=learning, 2=review, 3=relearning.
  /// New cards start at 1 (learning) with step=0.
  final int fsrsState;

  /// Learning/relearning step index (null when in review state).
  final int? fsrsStep;

  /// FSRS stability parameter (memory strength, in days).
  final double? fsrsStability;

  /// FSRS difficulty parameter (1.0–10.0).
  final double? fsrsDifficulty;

  /// When this card is next due for review.
  /// Default is epoch (1970) so ALTER TABLE migrations work with constant defaults.
  /// New notes get fsrsDue set explicitly to now in createNote.
  final DateTime fsrsDue;

  /// When this card was last reviewed (null = never studied = "new").
  final DateTime? fsrsLastReview;
  final DateTime createdAt;
  final DateTime updatedAt;
  const Note({
    required this.id,
    required this.deckId,
    required this.question,
    required this.option1,
    required this.option2,
    required this.option3,
    required this.option4,
    required this.answer,
    this.explanation,
    this.tags,
    required this.contentFormat,
    this.imagePath,
    required this.fsrsState,
    this.fsrsStep,
    this.fsrsStability,
    this.fsrsDifficulty,
    required this.fsrsDue,
    this.fsrsLastReview,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['deck_id'] = Variable<int>(deckId);
    map['question'] = Variable<String>(question);
    map['option1'] = Variable<String>(option1);
    map['option2'] = Variable<String>(option2);
    map['option3'] = Variable<String>(option3);
    map['option4'] = Variable<String>(option4);
    map['answer'] = Variable<int>(answer);
    if (!nullToAbsent || explanation != null) {
      map['explanation'] = Variable<String>(explanation);
    }
    if (!nullToAbsent || tags != null) {
      map['tags'] = Variable<String>(tags);
    }
    map['content_format'] = Variable<String>(contentFormat);
    if (!nullToAbsent || imagePath != null) {
      map['image_path'] = Variable<String>(imagePath);
    }
    map['fsrs_state'] = Variable<int>(fsrsState);
    if (!nullToAbsent || fsrsStep != null) {
      map['fsrs_step'] = Variable<int>(fsrsStep);
    }
    if (!nullToAbsent || fsrsStability != null) {
      map['fsrs_stability'] = Variable<double>(fsrsStability);
    }
    if (!nullToAbsent || fsrsDifficulty != null) {
      map['fsrs_difficulty'] = Variable<double>(fsrsDifficulty);
    }
    map['fsrs_due'] = Variable<DateTime>(fsrsDue);
    if (!nullToAbsent || fsrsLastReview != null) {
      map['fsrs_last_review'] = Variable<DateTime>(fsrsLastReview);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  NotesCompanion toCompanion(bool nullToAbsent) {
    return NotesCompanion(
      id: Value(id),
      deckId: Value(deckId),
      question: Value(question),
      option1: Value(option1),
      option2: Value(option2),
      option3: Value(option3),
      option4: Value(option4),
      answer: Value(answer),
      explanation: explanation == null && nullToAbsent
          ? const Value.absent()
          : Value(explanation),
      tags: tags == null && nullToAbsent ? const Value.absent() : Value(tags),
      contentFormat: Value(contentFormat),
      imagePath: imagePath == null && nullToAbsent
          ? const Value.absent()
          : Value(imagePath),
      fsrsState: Value(fsrsState),
      fsrsStep: fsrsStep == null && nullToAbsent
          ? const Value.absent()
          : Value(fsrsStep),
      fsrsStability: fsrsStability == null && nullToAbsent
          ? const Value.absent()
          : Value(fsrsStability),
      fsrsDifficulty: fsrsDifficulty == null && nullToAbsent
          ? const Value.absent()
          : Value(fsrsDifficulty),
      fsrsDue: Value(fsrsDue),
      fsrsLastReview: fsrsLastReview == null && nullToAbsent
          ? const Value.absent()
          : Value(fsrsLastReview),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory Note.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Note(
      id: serializer.fromJson<int>(json['id']),
      deckId: serializer.fromJson<int>(json['deckId']),
      question: serializer.fromJson<String>(json['question']),
      option1: serializer.fromJson<String>(json['option1']),
      option2: serializer.fromJson<String>(json['option2']),
      option3: serializer.fromJson<String>(json['option3']),
      option4: serializer.fromJson<String>(json['option4']),
      answer: serializer.fromJson<int>(json['answer']),
      explanation: serializer.fromJson<String?>(json['explanation']),
      tags: serializer.fromJson<String?>(json['tags']),
      contentFormat: serializer.fromJson<String>(json['contentFormat']),
      imagePath: serializer.fromJson<String?>(json['imagePath']),
      fsrsState: serializer.fromJson<int>(json['fsrsState']),
      fsrsStep: serializer.fromJson<int?>(json['fsrsStep']),
      fsrsStability: serializer.fromJson<double?>(json['fsrsStability']),
      fsrsDifficulty: serializer.fromJson<double?>(json['fsrsDifficulty']),
      fsrsDue: serializer.fromJson<DateTime>(json['fsrsDue']),
      fsrsLastReview: serializer.fromJson<DateTime?>(json['fsrsLastReview']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'deckId': serializer.toJson<int>(deckId),
      'question': serializer.toJson<String>(question),
      'option1': serializer.toJson<String>(option1),
      'option2': serializer.toJson<String>(option2),
      'option3': serializer.toJson<String>(option3),
      'option4': serializer.toJson<String>(option4),
      'answer': serializer.toJson<int>(answer),
      'explanation': serializer.toJson<String?>(explanation),
      'tags': serializer.toJson<String?>(tags),
      'contentFormat': serializer.toJson<String>(contentFormat),
      'imagePath': serializer.toJson<String?>(imagePath),
      'fsrsState': serializer.toJson<int>(fsrsState),
      'fsrsStep': serializer.toJson<int?>(fsrsStep),
      'fsrsStability': serializer.toJson<double?>(fsrsStability),
      'fsrsDifficulty': serializer.toJson<double?>(fsrsDifficulty),
      'fsrsDue': serializer.toJson<DateTime>(fsrsDue),
      'fsrsLastReview': serializer.toJson<DateTime?>(fsrsLastReview),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  Note copyWith({
    int? id,
    int? deckId,
    String? question,
    String? option1,
    String? option2,
    String? option3,
    String? option4,
    int? answer,
    Value<String?> explanation = const Value.absent(),
    Value<String?> tags = const Value.absent(),
    String? contentFormat,
    Value<String?> imagePath = const Value.absent(),
    int? fsrsState,
    Value<int?> fsrsStep = const Value.absent(),
    Value<double?> fsrsStability = const Value.absent(),
    Value<double?> fsrsDifficulty = const Value.absent(),
    DateTime? fsrsDue,
    Value<DateTime?> fsrsLastReview = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => Note(
    id: id ?? this.id,
    deckId: deckId ?? this.deckId,
    question: question ?? this.question,
    option1: option1 ?? this.option1,
    option2: option2 ?? this.option2,
    option3: option3 ?? this.option3,
    option4: option4 ?? this.option4,
    answer: answer ?? this.answer,
    explanation: explanation.present ? explanation.value : this.explanation,
    tags: tags.present ? tags.value : this.tags,
    contentFormat: contentFormat ?? this.contentFormat,
    imagePath: imagePath.present ? imagePath.value : this.imagePath,
    fsrsState: fsrsState ?? this.fsrsState,
    fsrsStep: fsrsStep.present ? fsrsStep.value : this.fsrsStep,
    fsrsStability: fsrsStability.present
        ? fsrsStability.value
        : this.fsrsStability,
    fsrsDifficulty: fsrsDifficulty.present
        ? fsrsDifficulty.value
        : this.fsrsDifficulty,
    fsrsDue: fsrsDue ?? this.fsrsDue,
    fsrsLastReview: fsrsLastReview.present
        ? fsrsLastReview.value
        : this.fsrsLastReview,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Note copyWithCompanion(NotesCompanion data) {
    return Note(
      id: data.id.present ? data.id.value : this.id,
      deckId: data.deckId.present ? data.deckId.value : this.deckId,
      question: data.question.present ? data.question.value : this.question,
      option1: data.option1.present ? data.option1.value : this.option1,
      option2: data.option2.present ? data.option2.value : this.option2,
      option3: data.option3.present ? data.option3.value : this.option3,
      option4: data.option4.present ? data.option4.value : this.option4,
      answer: data.answer.present ? data.answer.value : this.answer,
      explanation: data.explanation.present
          ? data.explanation.value
          : this.explanation,
      tags: data.tags.present ? data.tags.value : this.tags,
      contentFormat: data.contentFormat.present
          ? data.contentFormat.value
          : this.contentFormat,
      imagePath: data.imagePath.present ? data.imagePath.value : this.imagePath,
      fsrsState: data.fsrsState.present ? data.fsrsState.value : this.fsrsState,
      fsrsStep: data.fsrsStep.present ? data.fsrsStep.value : this.fsrsStep,
      fsrsStability: data.fsrsStability.present
          ? data.fsrsStability.value
          : this.fsrsStability,
      fsrsDifficulty: data.fsrsDifficulty.present
          ? data.fsrsDifficulty.value
          : this.fsrsDifficulty,
      fsrsDue: data.fsrsDue.present ? data.fsrsDue.value : this.fsrsDue,
      fsrsLastReview: data.fsrsLastReview.present
          ? data.fsrsLastReview.value
          : this.fsrsLastReview,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Note(')
          ..write('id: $id, ')
          ..write('deckId: $deckId, ')
          ..write('question: $question, ')
          ..write('option1: $option1, ')
          ..write('option2: $option2, ')
          ..write('option3: $option3, ')
          ..write('option4: $option4, ')
          ..write('answer: $answer, ')
          ..write('explanation: $explanation, ')
          ..write('tags: $tags, ')
          ..write('contentFormat: $contentFormat, ')
          ..write('imagePath: $imagePath, ')
          ..write('fsrsState: $fsrsState, ')
          ..write('fsrsStep: $fsrsStep, ')
          ..write('fsrsStability: $fsrsStability, ')
          ..write('fsrsDifficulty: $fsrsDifficulty, ')
          ..write('fsrsDue: $fsrsDue, ')
          ..write('fsrsLastReview: $fsrsLastReview, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    deckId,
    question,
    option1,
    option2,
    option3,
    option4,
    answer,
    explanation,
    tags,
    contentFormat,
    imagePath,
    fsrsState,
    fsrsStep,
    fsrsStability,
    fsrsDifficulty,
    fsrsDue,
    fsrsLastReview,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Note &&
          other.id == this.id &&
          other.deckId == this.deckId &&
          other.question == this.question &&
          other.option1 == this.option1 &&
          other.option2 == this.option2 &&
          other.option3 == this.option3 &&
          other.option4 == this.option4 &&
          other.answer == this.answer &&
          other.explanation == this.explanation &&
          other.tags == this.tags &&
          other.contentFormat == this.contentFormat &&
          other.imagePath == this.imagePath &&
          other.fsrsState == this.fsrsState &&
          other.fsrsStep == this.fsrsStep &&
          other.fsrsStability == this.fsrsStability &&
          other.fsrsDifficulty == this.fsrsDifficulty &&
          other.fsrsDue == this.fsrsDue &&
          other.fsrsLastReview == this.fsrsLastReview &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class NotesCompanion extends UpdateCompanion<Note> {
  final Value<int> id;
  final Value<int> deckId;
  final Value<String> question;
  final Value<String> option1;
  final Value<String> option2;
  final Value<String> option3;
  final Value<String> option4;
  final Value<int> answer;
  final Value<String?> explanation;
  final Value<String?> tags;
  final Value<String> contentFormat;
  final Value<String?> imagePath;
  final Value<int> fsrsState;
  final Value<int?> fsrsStep;
  final Value<double?> fsrsStability;
  final Value<double?> fsrsDifficulty;
  final Value<DateTime> fsrsDue;
  final Value<DateTime?> fsrsLastReview;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  const NotesCompanion({
    this.id = const Value.absent(),
    this.deckId = const Value.absent(),
    this.question = const Value.absent(),
    this.option1 = const Value.absent(),
    this.option2 = const Value.absent(),
    this.option3 = const Value.absent(),
    this.option4 = const Value.absent(),
    this.answer = const Value.absent(),
    this.explanation = const Value.absent(),
    this.tags = const Value.absent(),
    this.contentFormat = const Value.absent(),
    this.imagePath = const Value.absent(),
    this.fsrsState = const Value.absent(),
    this.fsrsStep = const Value.absent(),
    this.fsrsStability = const Value.absent(),
    this.fsrsDifficulty = const Value.absent(),
    this.fsrsDue = const Value.absent(),
    this.fsrsLastReview = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  NotesCompanion.insert({
    this.id = const Value.absent(),
    required int deckId,
    required String question,
    required String option1,
    required String option2,
    required String option3,
    required String option4,
    required int answer,
    this.explanation = const Value.absent(),
    this.tags = const Value.absent(),
    this.contentFormat = const Value.absent(),
    this.imagePath = const Value.absent(),
    this.fsrsState = const Value.absent(),
    this.fsrsStep = const Value.absent(),
    this.fsrsStability = const Value.absent(),
    this.fsrsDifficulty = const Value.absent(),
    this.fsrsDue = const Value.absent(),
    this.fsrsLastReview = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : deckId = Value(deckId),
       question = Value(question),
       option1 = Value(option1),
       option2 = Value(option2),
       option3 = Value(option3),
       option4 = Value(option4),
       answer = Value(answer);
  static Insertable<Note> custom({
    Expression<int>? id,
    Expression<int>? deckId,
    Expression<String>? question,
    Expression<String>? option1,
    Expression<String>? option2,
    Expression<String>? option3,
    Expression<String>? option4,
    Expression<int>? answer,
    Expression<String>? explanation,
    Expression<String>? tags,
    Expression<String>? contentFormat,
    Expression<String>? imagePath,
    Expression<int>? fsrsState,
    Expression<int>? fsrsStep,
    Expression<double>? fsrsStability,
    Expression<double>? fsrsDifficulty,
    Expression<DateTime>? fsrsDue,
    Expression<DateTime>? fsrsLastReview,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (deckId != null) 'deck_id': deckId,
      if (question != null) 'question': question,
      if (option1 != null) 'option1': option1,
      if (option2 != null) 'option2': option2,
      if (option3 != null) 'option3': option3,
      if (option4 != null) 'option4': option4,
      if (answer != null) 'answer': answer,
      if (explanation != null) 'explanation': explanation,
      if (tags != null) 'tags': tags,
      if (contentFormat != null) 'content_format': contentFormat,
      if (imagePath != null) 'image_path': imagePath,
      if (fsrsState != null) 'fsrs_state': fsrsState,
      if (fsrsStep != null) 'fsrs_step': fsrsStep,
      if (fsrsStability != null) 'fsrs_stability': fsrsStability,
      if (fsrsDifficulty != null) 'fsrs_difficulty': fsrsDifficulty,
      if (fsrsDue != null) 'fsrs_due': fsrsDue,
      if (fsrsLastReview != null) 'fsrs_last_review': fsrsLastReview,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  NotesCompanion copyWith({
    Value<int>? id,
    Value<int>? deckId,
    Value<String>? question,
    Value<String>? option1,
    Value<String>? option2,
    Value<String>? option3,
    Value<String>? option4,
    Value<int>? answer,
    Value<String?>? explanation,
    Value<String?>? tags,
    Value<String>? contentFormat,
    Value<String?>? imagePath,
    Value<int>? fsrsState,
    Value<int?>? fsrsStep,
    Value<double?>? fsrsStability,
    Value<double?>? fsrsDifficulty,
    Value<DateTime>? fsrsDue,
    Value<DateTime?>? fsrsLastReview,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
  }) {
    return NotesCompanion(
      id: id ?? this.id,
      deckId: deckId ?? this.deckId,
      question: question ?? this.question,
      option1: option1 ?? this.option1,
      option2: option2 ?? this.option2,
      option3: option3 ?? this.option3,
      option4: option4 ?? this.option4,
      answer: answer ?? this.answer,
      explanation: explanation ?? this.explanation,
      tags: tags ?? this.tags,
      contentFormat: contentFormat ?? this.contentFormat,
      imagePath: imagePath ?? this.imagePath,
      fsrsState: fsrsState ?? this.fsrsState,
      fsrsStep: fsrsStep ?? this.fsrsStep,
      fsrsStability: fsrsStability ?? this.fsrsStability,
      fsrsDifficulty: fsrsDifficulty ?? this.fsrsDifficulty,
      fsrsDue: fsrsDue ?? this.fsrsDue,
      fsrsLastReview: fsrsLastReview ?? this.fsrsLastReview,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (deckId.present) {
      map['deck_id'] = Variable<int>(deckId.value);
    }
    if (question.present) {
      map['question'] = Variable<String>(question.value);
    }
    if (option1.present) {
      map['option1'] = Variable<String>(option1.value);
    }
    if (option2.present) {
      map['option2'] = Variable<String>(option2.value);
    }
    if (option3.present) {
      map['option3'] = Variable<String>(option3.value);
    }
    if (option4.present) {
      map['option4'] = Variable<String>(option4.value);
    }
    if (answer.present) {
      map['answer'] = Variable<int>(answer.value);
    }
    if (explanation.present) {
      map['explanation'] = Variable<String>(explanation.value);
    }
    if (tags.present) {
      map['tags'] = Variable<String>(tags.value);
    }
    if (contentFormat.present) {
      map['content_format'] = Variable<String>(contentFormat.value);
    }
    if (imagePath.present) {
      map['image_path'] = Variable<String>(imagePath.value);
    }
    if (fsrsState.present) {
      map['fsrs_state'] = Variable<int>(fsrsState.value);
    }
    if (fsrsStep.present) {
      map['fsrs_step'] = Variable<int>(fsrsStep.value);
    }
    if (fsrsStability.present) {
      map['fsrs_stability'] = Variable<double>(fsrsStability.value);
    }
    if (fsrsDifficulty.present) {
      map['fsrs_difficulty'] = Variable<double>(fsrsDifficulty.value);
    }
    if (fsrsDue.present) {
      map['fsrs_due'] = Variable<DateTime>(fsrsDue.value);
    }
    if (fsrsLastReview.present) {
      map['fsrs_last_review'] = Variable<DateTime>(fsrsLastReview.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('NotesCompanion(')
          ..write('id: $id, ')
          ..write('deckId: $deckId, ')
          ..write('question: $question, ')
          ..write('option1: $option1, ')
          ..write('option2: $option2, ')
          ..write('option3: $option3, ')
          ..write('option4: $option4, ')
          ..write('answer: $answer, ')
          ..write('explanation: $explanation, ')
          ..write('tags: $tags, ')
          ..write('contentFormat: $contentFormat, ')
          ..write('imagePath: $imagePath, ')
          ..write('fsrsState: $fsrsState, ')
          ..write('fsrsStep: $fsrsStep, ')
          ..write('fsrsStability: $fsrsStability, ')
          ..write('fsrsDifficulty: $fsrsDifficulty, ')
          ..write('fsrsDue: $fsrsDue, ')
          ..write('fsrsLastReview: $fsrsLastReview, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $ReviewLogsTable extends ReviewLogs
    with TableInfo<$ReviewLogsTable, ReviewLog> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReviewLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _noteIdMeta = const VerificationMeta('noteId');
  @override
  late final GeneratedColumn<int> noteId = GeneratedColumn<int>(
    'note_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ratingMeta = const VerificationMeta('rating');
  @override
  late final GeneratedColumn<int> rating = GeneratedColumn<int>(
    'rating',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _reviewedAtMeta = const VerificationMeta(
    'reviewedAt',
  );
  @override
  late final GeneratedColumn<DateTime> reviewedAt = GeneratedColumn<DateTime>(
    'reviewed_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _reviewDurationMsMeta = const VerificationMeta(
    'reviewDurationMs',
  );
  @override
  late final GeneratedColumn<int> reviewDurationMs = GeneratedColumn<int>(
    'review_duration_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _stateBeforeMeta = const VerificationMeta(
    'stateBefore',
  );
  @override
  late final GeneratedColumn<int> stateBefore = GeneratedColumn<int>(
    'state_before',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stateAfterMeta = const VerificationMeta(
    'stateAfter',
  );
  @override
  late final GeneratedColumn<int> stateAfter = GeneratedColumn<int>(
    'state_after',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    noteId,
    rating,
    reviewedAt,
    reviewDurationMs,
    stateBefore,
    stateAfter,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'review_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReviewLog> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('note_id')) {
      context.handle(
        _noteIdMeta,
        noteId.isAcceptableOrUnknown(data['note_id']!, _noteIdMeta),
      );
    } else if (isInserting) {
      context.missing(_noteIdMeta);
    }
    if (data.containsKey('rating')) {
      context.handle(
        _ratingMeta,
        rating.isAcceptableOrUnknown(data['rating']!, _ratingMeta),
      );
    } else if (isInserting) {
      context.missing(_ratingMeta);
    }
    if (data.containsKey('reviewed_at')) {
      context.handle(
        _reviewedAtMeta,
        reviewedAt.isAcceptableOrUnknown(data['reviewed_at']!, _reviewedAtMeta),
      );
    }
    if (data.containsKey('review_duration_ms')) {
      context.handle(
        _reviewDurationMsMeta,
        reviewDurationMs.isAcceptableOrUnknown(
          data['review_duration_ms']!,
          _reviewDurationMsMeta,
        ),
      );
    }
    if (data.containsKey('state_before')) {
      context.handle(
        _stateBeforeMeta,
        stateBefore.isAcceptableOrUnknown(
          data['state_before']!,
          _stateBeforeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_stateBeforeMeta);
    }
    if (data.containsKey('state_after')) {
      context.handle(
        _stateAfterMeta,
        stateAfter.isAcceptableOrUnknown(data['state_after']!, _stateAfterMeta),
      );
    } else if (isInserting) {
      context.missing(_stateAfterMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ReviewLog map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReviewLog(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      noteId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}note_id'],
      )!,
      rating: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}rating'],
      )!,
      reviewedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}reviewed_at'],
      )!,
      reviewDurationMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}review_duration_ms'],
      ),
      stateBefore: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}state_before'],
      )!,
      stateAfter: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}state_after'],
      )!,
    );
  }

  @override
  $ReviewLogsTable createAlias(String alias) {
    return $ReviewLogsTable(attachedDatabase, alias);
  }
}

class ReviewLog extends DataClass implements Insertable<ReviewLog> {
  final int id;

  /// The note that was reviewed.
  final int noteId;

  /// Rating given: 1=again, 2=hard, 3=good, 4=easy.
  final int rating;

  /// When the review happened.
  final DateTime reviewedAt;

  /// How long the review took (milliseconds), if tracked.
  final int? reviewDurationMs;

  /// FSRS state before the review (1=learning, 2=review, 3=relearning).
  final int stateBefore;

  /// FSRS state after the review.
  final int stateAfter;
  const ReviewLog({
    required this.id,
    required this.noteId,
    required this.rating,
    required this.reviewedAt,
    this.reviewDurationMs,
    required this.stateBefore,
    required this.stateAfter,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['note_id'] = Variable<int>(noteId);
    map['rating'] = Variable<int>(rating);
    map['reviewed_at'] = Variable<DateTime>(reviewedAt);
    if (!nullToAbsent || reviewDurationMs != null) {
      map['review_duration_ms'] = Variable<int>(reviewDurationMs);
    }
    map['state_before'] = Variable<int>(stateBefore);
    map['state_after'] = Variable<int>(stateAfter);
    return map;
  }

  ReviewLogsCompanion toCompanion(bool nullToAbsent) {
    return ReviewLogsCompanion(
      id: Value(id),
      noteId: Value(noteId),
      rating: Value(rating),
      reviewedAt: Value(reviewedAt),
      reviewDurationMs: reviewDurationMs == null && nullToAbsent
          ? const Value.absent()
          : Value(reviewDurationMs),
      stateBefore: Value(stateBefore),
      stateAfter: Value(stateAfter),
    );
  }

  factory ReviewLog.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReviewLog(
      id: serializer.fromJson<int>(json['id']),
      noteId: serializer.fromJson<int>(json['noteId']),
      rating: serializer.fromJson<int>(json['rating']),
      reviewedAt: serializer.fromJson<DateTime>(json['reviewedAt']),
      reviewDurationMs: serializer.fromJson<int?>(json['reviewDurationMs']),
      stateBefore: serializer.fromJson<int>(json['stateBefore']),
      stateAfter: serializer.fromJson<int>(json['stateAfter']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'noteId': serializer.toJson<int>(noteId),
      'rating': serializer.toJson<int>(rating),
      'reviewedAt': serializer.toJson<DateTime>(reviewedAt),
      'reviewDurationMs': serializer.toJson<int?>(reviewDurationMs),
      'stateBefore': serializer.toJson<int>(stateBefore),
      'stateAfter': serializer.toJson<int>(stateAfter),
    };
  }

  ReviewLog copyWith({
    int? id,
    int? noteId,
    int? rating,
    DateTime? reviewedAt,
    Value<int?> reviewDurationMs = const Value.absent(),
    int? stateBefore,
    int? stateAfter,
  }) => ReviewLog(
    id: id ?? this.id,
    noteId: noteId ?? this.noteId,
    rating: rating ?? this.rating,
    reviewedAt: reviewedAt ?? this.reviewedAt,
    reviewDurationMs: reviewDurationMs.present
        ? reviewDurationMs.value
        : this.reviewDurationMs,
    stateBefore: stateBefore ?? this.stateBefore,
    stateAfter: stateAfter ?? this.stateAfter,
  );
  ReviewLog copyWithCompanion(ReviewLogsCompanion data) {
    return ReviewLog(
      id: data.id.present ? data.id.value : this.id,
      noteId: data.noteId.present ? data.noteId.value : this.noteId,
      rating: data.rating.present ? data.rating.value : this.rating,
      reviewedAt: data.reviewedAt.present
          ? data.reviewedAt.value
          : this.reviewedAt,
      reviewDurationMs: data.reviewDurationMs.present
          ? data.reviewDurationMs.value
          : this.reviewDurationMs,
      stateBefore: data.stateBefore.present
          ? data.stateBefore.value
          : this.stateBefore,
      stateAfter: data.stateAfter.present
          ? data.stateAfter.value
          : this.stateAfter,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReviewLog(')
          ..write('id: $id, ')
          ..write('noteId: $noteId, ')
          ..write('rating: $rating, ')
          ..write('reviewedAt: $reviewedAt, ')
          ..write('reviewDurationMs: $reviewDurationMs, ')
          ..write('stateBefore: $stateBefore, ')
          ..write('stateAfter: $stateAfter')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    noteId,
    rating,
    reviewedAt,
    reviewDurationMs,
    stateBefore,
    stateAfter,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReviewLog &&
          other.id == this.id &&
          other.noteId == this.noteId &&
          other.rating == this.rating &&
          other.reviewedAt == this.reviewedAt &&
          other.reviewDurationMs == this.reviewDurationMs &&
          other.stateBefore == this.stateBefore &&
          other.stateAfter == this.stateAfter);
}

class ReviewLogsCompanion extends UpdateCompanion<ReviewLog> {
  final Value<int> id;
  final Value<int> noteId;
  final Value<int> rating;
  final Value<DateTime> reviewedAt;
  final Value<int?> reviewDurationMs;
  final Value<int> stateBefore;
  final Value<int> stateAfter;
  const ReviewLogsCompanion({
    this.id = const Value.absent(),
    this.noteId = const Value.absent(),
    this.rating = const Value.absent(),
    this.reviewedAt = const Value.absent(),
    this.reviewDurationMs = const Value.absent(),
    this.stateBefore = const Value.absent(),
    this.stateAfter = const Value.absent(),
  });
  ReviewLogsCompanion.insert({
    this.id = const Value.absent(),
    required int noteId,
    required int rating,
    this.reviewedAt = const Value.absent(),
    this.reviewDurationMs = const Value.absent(),
    required int stateBefore,
    required int stateAfter,
  }) : noteId = Value(noteId),
       rating = Value(rating),
       stateBefore = Value(stateBefore),
       stateAfter = Value(stateAfter);
  static Insertable<ReviewLog> custom({
    Expression<int>? id,
    Expression<int>? noteId,
    Expression<int>? rating,
    Expression<DateTime>? reviewedAt,
    Expression<int>? reviewDurationMs,
    Expression<int>? stateBefore,
    Expression<int>? stateAfter,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (noteId != null) 'note_id': noteId,
      if (rating != null) 'rating': rating,
      if (reviewedAt != null) 'reviewed_at': reviewedAt,
      if (reviewDurationMs != null) 'review_duration_ms': reviewDurationMs,
      if (stateBefore != null) 'state_before': stateBefore,
      if (stateAfter != null) 'state_after': stateAfter,
    });
  }

  ReviewLogsCompanion copyWith({
    Value<int>? id,
    Value<int>? noteId,
    Value<int>? rating,
    Value<DateTime>? reviewedAt,
    Value<int?>? reviewDurationMs,
    Value<int>? stateBefore,
    Value<int>? stateAfter,
  }) {
    return ReviewLogsCompanion(
      id: id ?? this.id,
      noteId: noteId ?? this.noteId,
      rating: rating ?? this.rating,
      reviewedAt: reviewedAt ?? this.reviewedAt,
      reviewDurationMs: reviewDurationMs ?? this.reviewDurationMs,
      stateBefore: stateBefore ?? this.stateBefore,
      stateAfter: stateAfter ?? this.stateAfter,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (noteId.present) {
      map['note_id'] = Variable<int>(noteId.value);
    }
    if (rating.present) {
      map['rating'] = Variable<int>(rating.value);
    }
    if (reviewedAt.present) {
      map['reviewed_at'] = Variable<DateTime>(reviewedAt.value);
    }
    if (reviewDurationMs.present) {
      map['review_duration_ms'] = Variable<int>(reviewDurationMs.value);
    }
    if (stateBefore.present) {
      map['state_before'] = Variable<int>(stateBefore.value);
    }
    if (stateAfter.present) {
      map['state_after'] = Variable<int>(stateAfter.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReviewLogsCompanion(')
          ..write('id: $id, ')
          ..write('noteId: $noteId, ')
          ..write('rating: $rating, ')
          ..write('reviewedAt: $reviewedAt, ')
          ..write('reviewDurationMs: $reviewDurationMs, ')
          ..write('stateBefore: $stateBefore, ')
          ..write('stateAfter: $stateAfter')
          ..write(')'))
        .toString();
  }
}

abstract class _$GlyphDatabase extends GeneratedDatabase {
  _$GlyphDatabase(QueryExecutor e) : super(e);
  $GlyphDatabaseManager get managers => $GlyphDatabaseManager(this);
  late final $DecksTable decks = $DecksTable(this);
  late final $NotesTable notes = $NotesTable(this);
  late final $ReviewLogsTable reviewLogs = $ReviewLogsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    decks,
    notes,
    reviewLogs,
  ];
}

typedef $$DecksTableCreateCompanionBuilder =
    DecksCompanion Function({
      Value<int> id,
      required String name,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
    });
typedef $$DecksTableUpdateCompanionBuilder =
    DecksCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
    });

class $$DecksTableFilterComposer
    extends Composer<_$GlyphDatabase, $DecksTable> {
  $$DecksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DecksTableOrderingComposer
    extends Composer<_$GlyphDatabase, $DecksTable> {
  $$DecksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DecksTableAnnotationComposer
    extends Composer<_$GlyphDatabase, $DecksTable> {
  $$DecksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$DecksTableTableManager
    extends
        RootTableManager<
          _$GlyphDatabase,
          $DecksTable,
          Deck,
          $$DecksTableFilterComposer,
          $$DecksTableOrderingComposer,
          $$DecksTableAnnotationComposer,
          $$DecksTableCreateCompanionBuilder,
          $$DecksTableUpdateCompanionBuilder,
          (Deck, BaseReferences<_$GlyphDatabase, $DecksTable, Deck>),
          Deck,
          PrefetchHooks Function()
        > {
  $$DecksTableTableManager(_$GlyphDatabase db, $DecksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DecksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DecksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DecksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => DecksCompanion(
                id: id,
                name: name,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => DecksCompanion.insert(
                id: id,
                name: name,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DecksTableProcessedTableManager =
    ProcessedTableManager<
      _$GlyphDatabase,
      $DecksTable,
      Deck,
      $$DecksTableFilterComposer,
      $$DecksTableOrderingComposer,
      $$DecksTableAnnotationComposer,
      $$DecksTableCreateCompanionBuilder,
      $$DecksTableUpdateCompanionBuilder,
      (Deck, BaseReferences<_$GlyphDatabase, $DecksTable, Deck>),
      Deck,
      PrefetchHooks Function()
    >;
typedef $$NotesTableCreateCompanionBuilder =
    NotesCompanion Function({
      Value<int> id,
      required int deckId,
      required String question,
      required String option1,
      required String option2,
      required String option3,
      required String option4,
      required int answer,
      Value<String?> explanation,
      Value<String?> tags,
      Value<String> contentFormat,
      Value<String?> imagePath,
      Value<int> fsrsState,
      Value<int?> fsrsStep,
      Value<double?> fsrsStability,
      Value<double?> fsrsDifficulty,
      Value<DateTime> fsrsDue,
      Value<DateTime?> fsrsLastReview,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
    });
typedef $$NotesTableUpdateCompanionBuilder =
    NotesCompanion Function({
      Value<int> id,
      Value<int> deckId,
      Value<String> question,
      Value<String> option1,
      Value<String> option2,
      Value<String> option3,
      Value<String> option4,
      Value<int> answer,
      Value<String?> explanation,
      Value<String?> tags,
      Value<String> contentFormat,
      Value<String?> imagePath,
      Value<int> fsrsState,
      Value<int?> fsrsStep,
      Value<double?> fsrsStability,
      Value<double?> fsrsDifficulty,
      Value<DateTime> fsrsDue,
      Value<DateTime?> fsrsLastReview,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
    });

class $$NotesTableFilterComposer
    extends Composer<_$GlyphDatabase, $NotesTable> {
  $$NotesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deckId => $composableBuilder(
    column: $table.deckId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get question => $composableBuilder(
    column: $table.question,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get option1 => $composableBuilder(
    column: $table.option1,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get option2 => $composableBuilder(
    column: $table.option2,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get option3 => $composableBuilder(
    column: $table.option3,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get option4 => $composableBuilder(
    column: $table.option4,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get answer => $composableBuilder(
    column: $table.answer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get explanation => $composableBuilder(
    column: $table.explanation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tags => $composableBuilder(
    column: $table.tags,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contentFormat => $composableBuilder(
    column: $table.contentFormat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get imagePath => $composableBuilder(
    column: $table.imagePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fsrsState => $composableBuilder(
    column: $table.fsrsState,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fsrsStep => $composableBuilder(
    column: $table.fsrsStep,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get fsrsStability => $composableBuilder(
    column: $table.fsrsStability,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get fsrsDifficulty => $composableBuilder(
    column: $table.fsrsDifficulty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get fsrsDue => $composableBuilder(
    column: $table.fsrsDue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get fsrsLastReview => $composableBuilder(
    column: $table.fsrsLastReview,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$NotesTableOrderingComposer
    extends Composer<_$GlyphDatabase, $NotesTable> {
  $$NotesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deckId => $composableBuilder(
    column: $table.deckId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get question => $composableBuilder(
    column: $table.question,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get option1 => $composableBuilder(
    column: $table.option1,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get option2 => $composableBuilder(
    column: $table.option2,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get option3 => $composableBuilder(
    column: $table.option3,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get option4 => $composableBuilder(
    column: $table.option4,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get answer => $composableBuilder(
    column: $table.answer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get explanation => $composableBuilder(
    column: $table.explanation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tags => $composableBuilder(
    column: $table.tags,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contentFormat => $composableBuilder(
    column: $table.contentFormat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get imagePath => $composableBuilder(
    column: $table.imagePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fsrsState => $composableBuilder(
    column: $table.fsrsState,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fsrsStep => $composableBuilder(
    column: $table.fsrsStep,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get fsrsStability => $composableBuilder(
    column: $table.fsrsStability,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get fsrsDifficulty => $composableBuilder(
    column: $table.fsrsDifficulty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get fsrsDue => $composableBuilder(
    column: $table.fsrsDue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get fsrsLastReview => $composableBuilder(
    column: $table.fsrsLastReview,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$NotesTableAnnotationComposer
    extends Composer<_$GlyphDatabase, $NotesTable> {
  $$NotesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get deckId =>
      $composableBuilder(column: $table.deckId, builder: (column) => column);

  GeneratedColumn<String> get question =>
      $composableBuilder(column: $table.question, builder: (column) => column);

  GeneratedColumn<String> get option1 =>
      $composableBuilder(column: $table.option1, builder: (column) => column);

  GeneratedColumn<String> get option2 =>
      $composableBuilder(column: $table.option2, builder: (column) => column);

  GeneratedColumn<String> get option3 =>
      $composableBuilder(column: $table.option3, builder: (column) => column);

  GeneratedColumn<String> get option4 =>
      $composableBuilder(column: $table.option4, builder: (column) => column);

  GeneratedColumn<int> get answer =>
      $composableBuilder(column: $table.answer, builder: (column) => column);

  GeneratedColumn<String> get explanation => $composableBuilder(
    column: $table.explanation,
    builder: (column) => column,
  );

  GeneratedColumn<String> get tags =>
      $composableBuilder(column: $table.tags, builder: (column) => column);

  GeneratedColumn<String> get contentFormat => $composableBuilder(
    column: $table.contentFormat,
    builder: (column) => column,
  );

  GeneratedColumn<String> get imagePath =>
      $composableBuilder(column: $table.imagePath, builder: (column) => column);

  GeneratedColumn<int> get fsrsState =>
      $composableBuilder(column: $table.fsrsState, builder: (column) => column);

  GeneratedColumn<int> get fsrsStep =>
      $composableBuilder(column: $table.fsrsStep, builder: (column) => column);

  GeneratedColumn<double> get fsrsStability => $composableBuilder(
    column: $table.fsrsStability,
    builder: (column) => column,
  );

  GeneratedColumn<double> get fsrsDifficulty => $composableBuilder(
    column: $table.fsrsDifficulty,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get fsrsDue =>
      $composableBuilder(column: $table.fsrsDue, builder: (column) => column);

  GeneratedColumn<DateTime> get fsrsLastReview => $composableBuilder(
    column: $table.fsrsLastReview,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$NotesTableTableManager
    extends
        RootTableManager<
          _$GlyphDatabase,
          $NotesTable,
          Note,
          $$NotesTableFilterComposer,
          $$NotesTableOrderingComposer,
          $$NotesTableAnnotationComposer,
          $$NotesTableCreateCompanionBuilder,
          $$NotesTableUpdateCompanionBuilder,
          (Note, BaseReferences<_$GlyphDatabase, $NotesTable, Note>),
          Note,
          PrefetchHooks Function()
        > {
  $$NotesTableTableManager(_$GlyphDatabase db, $NotesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$NotesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$NotesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$NotesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> deckId = const Value.absent(),
                Value<String> question = const Value.absent(),
                Value<String> option1 = const Value.absent(),
                Value<String> option2 = const Value.absent(),
                Value<String> option3 = const Value.absent(),
                Value<String> option4 = const Value.absent(),
                Value<int> answer = const Value.absent(),
                Value<String?> explanation = const Value.absent(),
                Value<String?> tags = const Value.absent(),
                Value<String> contentFormat = const Value.absent(),
                Value<String?> imagePath = const Value.absent(),
                Value<int> fsrsState = const Value.absent(),
                Value<int?> fsrsStep = const Value.absent(),
                Value<double?> fsrsStability = const Value.absent(),
                Value<double?> fsrsDifficulty = const Value.absent(),
                Value<DateTime> fsrsDue = const Value.absent(),
                Value<DateTime?> fsrsLastReview = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => NotesCompanion(
                id: id,
                deckId: deckId,
                question: question,
                option1: option1,
                option2: option2,
                option3: option3,
                option4: option4,
                answer: answer,
                explanation: explanation,
                tags: tags,
                contentFormat: contentFormat,
                imagePath: imagePath,
                fsrsState: fsrsState,
                fsrsStep: fsrsStep,
                fsrsStability: fsrsStability,
                fsrsDifficulty: fsrsDifficulty,
                fsrsDue: fsrsDue,
                fsrsLastReview: fsrsLastReview,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int deckId,
                required String question,
                required String option1,
                required String option2,
                required String option3,
                required String option4,
                required int answer,
                Value<String?> explanation = const Value.absent(),
                Value<String?> tags = const Value.absent(),
                Value<String> contentFormat = const Value.absent(),
                Value<String?> imagePath = const Value.absent(),
                Value<int> fsrsState = const Value.absent(),
                Value<int?> fsrsStep = const Value.absent(),
                Value<double?> fsrsStability = const Value.absent(),
                Value<double?> fsrsDifficulty = const Value.absent(),
                Value<DateTime> fsrsDue = const Value.absent(),
                Value<DateTime?> fsrsLastReview = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => NotesCompanion.insert(
                id: id,
                deckId: deckId,
                question: question,
                option1: option1,
                option2: option2,
                option3: option3,
                option4: option4,
                answer: answer,
                explanation: explanation,
                tags: tags,
                contentFormat: contentFormat,
                imagePath: imagePath,
                fsrsState: fsrsState,
                fsrsStep: fsrsStep,
                fsrsStability: fsrsStability,
                fsrsDifficulty: fsrsDifficulty,
                fsrsDue: fsrsDue,
                fsrsLastReview: fsrsLastReview,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$NotesTableProcessedTableManager =
    ProcessedTableManager<
      _$GlyphDatabase,
      $NotesTable,
      Note,
      $$NotesTableFilterComposer,
      $$NotesTableOrderingComposer,
      $$NotesTableAnnotationComposer,
      $$NotesTableCreateCompanionBuilder,
      $$NotesTableUpdateCompanionBuilder,
      (Note, BaseReferences<_$GlyphDatabase, $NotesTable, Note>),
      Note,
      PrefetchHooks Function()
    >;
typedef $$ReviewLogsTableCreateCompanionBuilder =
    ReviewLogsCompanion Function({
      Value<int> id,
      required int noteId,
      required int rating,
      Value<DateTime> reviewedAt,
      Value<int?> reviewDurationMs,
      required int stateBefore,
      required int stateAfter,
    });
typedef $$ReviewLogsTableUpdateCompanionBuilder =
    ReviewLogsCompanion Function({
      Value<int> id,
      Value<int> noteId,
      Value<int> rating,
      Value<DateTime> reviewedAt,
      Value<int?> reviewDurationMs,
      Value<int> stateBefore,
      Value<int> stateAfter,
    });

class $$ReviewLogsTableFilterComposer
    extends Composer<_$GlyphDatabase, $ReviewLogsTable> {
  $$ReviewLogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get noteId => $composableBuilder(
    column: $table.noteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rating => $composableBuilder(
    column: $table.rating,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get reviewedAt => $composableBuilder(
    column: $table.reviewedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get reviewDurationMs => $composableBuilder(
    column: $table.reviewDurationMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get stateBefore => $composableBuilder(
    column: $table.stateBefore,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get stateAfter => $composableBuilder(
    column: $table.stateAfter,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ReviewLogsTableOrderingComposer
    extends Composer<_$GlyphDatabase, $ReviewLogsTable> {
  $$ReviewLogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get noteId => $composableBuilder(
    column: $table.noteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rating => $composableBuilder(
    column: $table.rating,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get reviewedAt => $composableBuilder(
    column: $table.reviewedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get reviewDurationMs => $composableBuilder(
    column: $table.reviewDurationMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get stateBefore => $composableBuilder(
    column: $table.stateBefore,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get stateAfter => $composableBuilder(
    column: $table.stateAfter,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ReviewLogsTableAnnotationComposer
    extends Composer<_$GlyphDatabase, $ReviewLogsTable> {
  $$ReviewLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get noteId =>
      $composableBuilder(column: $table.noteId, builder: (column) => column);

  GeneratedColumn<int> get rating =>
      $composableBuilder(column: $table.rating, builder: (column) => column);

  GeneratedColumn<DateTime> get reviewedAt => $composableBuilder(
    column: $table.reviewedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get reviewDurationMs => $composableBuilder(
    column: $table.reviewDurationMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get stateBefore => $composableBuilder(
    column: $table.stateBefore,
    builder: (column) => column,
  );

  GeneratedColumn<int> get stateAfter => $composableBuilder(
    column: $table.stateAfter,
    builder: (column) => column,
  );
}

class $$ReviewLogsTableTableManager
    extends
        RootTableManager<
          _$GlyphDatabase,
          $ReviewLogsTable,
          ReviewLog,
          $$ReviewLogsTableFilterComposer,
          $$ReviewLogsTableOrderingComposer,
          $$ReviewLogsTableAnnotationComposer,
          $$ReviewLogsTableCreateCompanionBuilder,
          $$ReviewLogsTableUpdateCompanionBuilder,
          (
            ReviewLog,
            BaseReferences<_$GlyphDatabase, $ReviewLogsTable, ReviewLog>,
          ),
          ReviewLog,
          PrefetchHooks Function()
        > {
  $$ReviewLogsTableTableManager(_$GlyphDatabase db, $ReviewLogsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReviewLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReviewLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReviewLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> noteId = const Value.absent(),
                Value<int> rating = const Value.absent(),
                Value<DateTime> reviewedAt = const Value.absent(),
                Value<int?> reviewDurationMs = const Value.absent(),
                Value<int> stateBefore = const Value.absent(),
                Value<int> stateAfter = const Value.absent(),
              }) => ReviewLogsCompanion(
                id: id,
                noteId: noteId,
                rating: rating,
                reviewedAt: reviewedAt,
                reviewDurationMs: reviewDurationMs,
                stateBefore: stateBefore,
                stateAfter: stateAfter,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int noteId,
                required int rating,
                Value<DateTime> reviewedAt = const Value.absent(),
                Value<int?> reviewDurationMs = const Value.absent(),
                required int stateBefore,
                required int stateAfter,
              }) => ReviewLogsCompanion.insert(
                id: id,
                noteId: noteId,
                rating: rating,
                reviewedAt: reviewedAt,
                reviewDurationMs: reviewDurationMs,
                stateBefore: stateBefore,
                stateAfter: stateAfter,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ReviewLogsTableProcessedTableManager =
    ProcessedTableManager<
      _$GlyphDatabase,
      $ReviewLogsTable,
      ReviewLog,
      $$ReviewLogsTableFilterComposer,
      $$ReviewLogsTableOrderingComposer,
      $$ReviewLogsTableAnnotationComposer,
      $$ReviewLogsTableCreateCompanionBuilder,
      $$ReviewLogsTableUpdateCompanionBuilder,
      (ReviewLog, BaseReferences<_$GlyphDatabase, $ReviewLogsTable, ReviewLog>),
      ReviewLog,
      PrefetchHooks Function()
    >;

class $GlyphDatabaseManager {
  final _$GlyphDatabase _db;
  $GlyphDatabaseManager(this._db);
  $$DecksTableTableManager get decks =>
      $$DecksTableTableManager(_db, _db.decks);
  $$NotesTableTableManager get notes =>
      $$NotesTableTableManager(_db, _db.notes);
  $$ReviewLogsTableTableManager get reviewLogs =>
      $$ReviewLogsTableTableManager(_db, _db.reviewLogs);
}
