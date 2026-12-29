// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'study_database.dart';

// ignore_for_file: type=lint
class $StudySubjectsTable extends StudySubjects
    with TableInfo<$StudySubjectsTable, StudySubjectRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StudySubjectsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _environmentIdMeta = const VerificationMeta(
    'environmentId',
  );
  @override
  late final GeneratedColumn<String> environmentId = GeneratedColumn<String>(
    'environment_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _portableIdMeta = const VerificationMeta(
    'portableId',
  );
  @override
  late final GeneratedColumn<String> portableId = GeneratedColumn<String>(
    'portable_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _classLevelMeta = const VerificationMeta(
    'classLevel',
  );
  @override
  late final GeneratedColumn<String> classLevel = GeneratedColumn<String>(
    'class_level',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _streamMeta = const VerificationMeta('stream');
  @override
  late final GeneratedColumn<String> stream = GeneratedColumn<String>(
    'stream',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _languageMeta = const VerificationMeta(
    'language',
  );
  @override
  late final GeneratedColumn<String> language = GeneratedColumn<String>(
    'language',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _iconKeyMeta = const VerificationMeta(
    'iconKey',
  );
  @override
  late final GeneratedColumn<String> iconKey = GeneratedColumn<String>(
    'icon_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _colorMeta = const VerificationMeta('color');
  @override
  late final GeneratedColumn<int> color = GeneratedColumn<int>(
    'color',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _subjectFamilyMeta = const VerificationMeta(
    'subjectFamily',
  );
  @override
  late final GeneratedColumn<String> subjectFamily = GeneratedColumn<String>(
    'subject_family',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('general'),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    environmentId,
    userId,
    id,
    portableId,
    name,
    classLevel,
    stream,
    language,
    iconKey,
    color,
    subjectFamily,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'study_subjects';
  @override
  VerificationContext validateIntegrity(
    Insertable<StudySubjectRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('environment_id')) {
      context.handle(
        _environmentIdMeta,
        environmentId.isAcceptableOrUnknown(
          data['environment_id']!,
          _environmentIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_environmentIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('portable_id')) {
      context.handle(
        _portableIdMeta,
        portableId.isAcceptableOrUnknown(data['portable_id']!, _portableIdMeta),
      );
    } else if (isInserting) {
      context.missing(_portableIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('class_level')) {
      context.handle(
        _classLevelMeta,
        classLevel.isAcceptableOrUnknown(data['class_level']!, _classLevelMeta),
      );
    } else if (isInserting) {
      context.missing(_classLevelMeta);
    }
    if (data.containsKey('stream')) {
      context.handle(
        _streamMeta,
        stream.isAcceptableOrUnknown(data['stream']!, _streamMeta),
      );
    }
    if (data.containsKey('language')) {
      context.handle(
        _languageMeta,
        language.isAcceptableOrUnknown(data['language']!, _languageMeta),
      );
    } else if (isInserting) {
      context.missing(_languageMeta);
    }
    if (data.containsKey('icon_key')) {
      context.handle(
        _iconKeyMeta,
        iconKey.isAcceptableOrUnknown(data['icon_key']!, _iconKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_iconKeyMeta);
    }
    if (data.containsKey('color')) {
      context.handle(
        _colorMeta,
        color.isAcceptableOrUnknown(data['color']!, _colorMeta),
      );
    } else if (isInserting) {
      context.missing(_colorMeta);
    }
    if (data.containsKey('subject_family')) {
      context.handle(
        _subjectFamilyMeta,
        subjectFamily.isAcceptableOrUnknown(
          data['subject_family']!,
          _subjectFamilyMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {environmentId, userId, id};
  @override
  StudySubjectRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StudySubjectRow(
      environmentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}environment_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      portableId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}portable_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      classLevel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}class_level'],
      )!,
      stream: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}stream'],
      ),
      language: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}language'],
      )!,
      iconKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon_key'],
      )!,
      color: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}color'],
      )!,
      subjectFamily: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subject_family'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $StudySubjectsTable createAlias(String alias) {
    return $StudySubjectsTable(attachedDatabase, alias);
  }
}

class StudySubjectRow extends DataClass implements Insertable<StudySubjectRow> {
  final String environmentId;
  final String userId;
  final String id;
  final String portableId;
  final String name;
  final String classLevel;
  final String? stream;
  final String language;
  final String iconKey;
  final int color;

  /// Shared curriculum family from the platform; 'general' for the student's
  /// own subjects and for rows written before the family existed.
  final String subjectFamily;
  final int createdAt;
  final int updatedAt;
  const StudySubjectRow({
    required this.environmentId,
    required this.userId,
    required this.id,
    required this.portableId,
    required this.name,
    required this.classLevel,
    this.stream,
    required this.language,
    required this.iconKey,
    required this.color,
    required this.subjectFamily,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['environment_id'] = Variable<String>(environmentId);
    map['user_id'] = Variable<String>(userId);
    map['id'] = Variable<String>(id);
    map['portable_id'] = Variable<String>(portableId);
    map['name'] = Variable<String>(name);
    map['class_level'] = Variable<String>(classLevel);
    if (!nullToAbsent || stream != null) {
      map['stream'] = Variable<String>(stream);
    }
    map['language'] = Variable<String>(language);
    map['icon_key'] = Variable<String>(iconKey);
    map['color'] = Variable<int>(color);
    map['subject_family'] = Variable<String>(subjectFamily);
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  StudySubjectsCompanion toCompanion(bool nullToAbsent) {
    return StudySubjectsCompanion(
      environmentId: Value(environmentId),
      userId: Value(userId),
      id: Value(id),
      portableId: Value(portableId),
      name: Value(name),
      classLevel: Value(classLevel),
      stream: stream == null && nullToAbsent
          ? const Value.absent()
          : Value(stream),
      language: Value(language),
      iconKey: Value(iconKey),
      color: Value(color),
      subjectFamily: Value(subjectFamily),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory StudySubjectRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StudySubjectRow(
      environmentId: serializer.fromJson<String>(json['environmentId']),
      userId: serializer.fromJson<String>(json['userId']),
      id: serializer.fromJson<String>(json['id']),
      portableId: serializer.fromJson<String>(json['portableId']),
      name: serializer.fromJson<String>(json['name']),
      classLevel: serializer.fromJson<String>(json['classLevel']),
      stream: serializer.fromJson<String?>(json['stream']),
      language: serializer.fromJson<String>(json['language']),
      iconKey: serializer.fromJson<String>(json['iconKey']),
      color: serializer.fromJson<int>(json['color']),
      subjectFamily: serializer.fromJson<String>(json['subjectFamily']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'environmentId': serializer.toJson<String>(environmentId),
      'userId': serializer.toJson<String>(userId),
      'id': serializer.toJson<String>(id),
      'portableId': serializer.toJson<String>(portableId),
      'name': serializer.toJson<String>(name),
      'classLevel': serializer.toJson<String>(classLevel),
      'stream': serializer.toJson<String?>(stream),
      'language': serializer.toJson<String>(language),
      'iconKey': serializer.toJson<String>(iconKey),
      'color': serializer.toJson<int>(color),
      'subjectFamily': serializer.toJson<String>(subjectFamily),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  StudySubjectRow copyWith({
    String? environmentId,
    String? userId,
    String? id,
    String? portableId,
    String? name,
    String? classLevel,
    Value<String?> stream = const Value.absent(),
    String? language,
    String? iconKey,
    int? color,
    String? subjectFamily,
    int? createdAt,
    int? updatedAt,
  }) => StudySubjectRow(
    environmentId: environmentId ?? this.environmentId,
    userId: userId ?? this.userId,
    id: id ?? this.id,
    portableId: portableId ?? this.portableId,
    name: name ?? this.name,
    classLevel: classLevel ?? this.classLevel,
    stream: stream.present ? stream.value : this.stream,
    language: language ?? this.language,
    iconKey: iconKey ?? this.iconKey,
    color: color ?? this.color,
    subjectFamily: subjectFamily ?? this.subjectFamily,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  StudySubjectRow copyWithCompanion(StudySubjectsCompanion data) {
    return StudySubjectRow(
      environmentId: data.environmentId.present
          ? data.environmentId.value
          : this.environmentId,
      userId: data.userId.present ? data.userId.value : this.userId,
      id: data.id.present ? data.id.value : this.id,
      portableId: data.portableId.present
          ? data.portableId.value
          : this.portableId,
      name: data.name.present ? data.name.value : this.name,
      classLevel: data.classLevel.present
          ? data.classLevel.value
          : this.classLevel,
      stream: data.stream.present ? data.stream.value : this.stream,
      language: data.language.present ? data.language.value : this.language,
      iconKey: data.iconKey.present ? data.iconKey.value : this.iconKey,
      color: data.color.present ? data.color.value : this.color,
      subjectFamily: data.subjectFamily.present
          ? data.subjectFamily.value
          : this.subjectFamily,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StudySubjectRow(')
          ..write('environmentId: $environmentId, ')
          ..write('userId: $userId, ')
          ..write('id: $id, ')
          ..write('portableId: $portableId, ')
          ..write('name: $name, ')
          ..write('classLevel: $classLevel, ')
          ..write('stream: $stream, ')
          ..write('language: $language, ')
          ..write('iconKey: $iconKey, ')
          ..write('color: $color, ')
          ..write('subjectFamily: $subjectFamily, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    environmentId,
    userId,
    id,
    portableId,
    name,
    classLevel,
    stream,
    language,
    iconKey,
    color,
    subjectFamily,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StudySubjectRow &&
          other.environmentId == this.environmentId &&
          other.userId == this.userId &&
          other.id == this.id &&
          other.portableId == this.portableId &&
          other.name == this.name &&
          other.classLevel == this.classLevel &&
          other.stream == this.stream &&
          other.language == this.language &&
          other.iconKey == this.iconKey &&
          other.color == this.color &&
          other.subjectFamily == this.subjectFamily &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class StudySubjectsCompanion extends UpdateCompanion<StudySubjectRow> {
  final Value<String> environmentId;
  final Value<String> userId;
  final Value<String> id;
  final Value<String> portableId;
  final Value<String> name;
  final Value<String> classLevel;
  final Value<String?> stream;
  final Value<String> language;
  final Value<String> iconKey;
  final Value<int> color;
  final Value<String> subjectFamily;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const StudySubjectsCompanion({
    this.environmentId = const Value.absent(),
    this.userId = const Value.absent(),
    this.id = const Value.absent(),
    this.portableId = const Value.absent(),
    this.name = const Value.absent(),
    this.classLevel = const Value.absent(),
    this.stream = const Value.absent(),
    this.language = const Value.absent(),
    this.iconKey = const Value.absent(),
    this.color = const Value.absent(),
    this.subjectFamily = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StudySubjectsCompanion.insert({
    required String environmentId,
    required String userId,
    required String id,
    required String portableId,
    required String name,
    required String classLevel,
    this.stream = const Value.absent(),
    required String language,
    required String iconKey,
    required int color,
    this.subjectFamily = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : environmentId = Value(environmentId),
       userId = Value(userId),
       id = Value(id),
       portableId = Value(portableId),
       name = Value(name),
       classLevel = Value(classLevel),
       language = Value(language),
       iconKey = Value(iconKey),
       color = Value(color),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<StudySubjectRow> custom({
    Expression<String>? environmentId,
    Expression<String>? userId,
    Expression<String>? id,
    Expression<String>? portableId,
    Expression<String>? name,
    Expression<String>? classLevel,
    Expression<String>? stream,
    Expression<String>? language,
    Expression<String>? iconKey,
    Expression<int>? color,
    Expression<String>? subjectFamily,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (environmentId != null) 'environment_id': environmentId,
      if (userId != null) 'user_id': userId,
      if (id != null) 'id': id,
      if (portableId != null) 'portable_id': portableId,
      if (name != null) 'name': name,
      if (classLevel != null) 'class_level': classLevel,
      if (stream != null) 'stream': stream,
      if (language != null) 'language': language,
      if (iconKey != null) 'icon_key': iconKey,
      if (color != null) 'color': color,
      if (subjectFamily != null) 'subject_family': subjectFamily,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StudySubjectsCompanion copyWith({
    Value<String>? environmentId,
    Value<String>? userId,
    Value<String>? id,
    Value<String>? portableId,
    Value<String>? name,
    Value<String>? classLevel,
    Value<String?>? stream,
    Value<String>? language,
    Value<String>? iconKey,
    Value<int>? color,
    Value<String>? subjectFamily,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return StudySubjectsCompanion(
      environmentId: environmentId ?? this.environmentId,
      userId: userId ?? this.userId,
      id: id ?? this.id,
      portableId: portableId ?? this.portableId,
      name: name ?? this.name,
      classLevel: classLevel ?? this.classLevel,
      stream: stream ?? this.stream,
      language: language ?? this.language,
      iconKey: iconKey ?? this.iconKey,
      color: color ?? this.color,
      subjectFamily: subjectFamily ?? this.subjectFamily,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (environmentId.present) {
      map['environment_id'] = Variable<String>(environmentId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (portableId.present) {
      map['portable_id'] = Variable<String>(portableId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (classLevel.present) {
      map['class_level'] = Variable<String>(classLevel.value);
    }
    if (stream.present) {
      map['stream'] = Variable<String>(stream.value);
    }
    if (language.present) {
      map['language'] = Variable<String>(language.value);
    }
    if (iconKey.present) {
      map['icon_key'] = Variable<String>(iconKey.value);
    }
    if (color.present) {
      map['color'] = Variable<int>(color.value);
    }
    if (subjectFamily.present) {
      map['subject_family'] = Variable<String>(subjectFamily.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StudySubjectsCompanion(')
          ..write('environmentId: $environmentId, ')
          ..write('userId: $userId, ')
          ..write('id: $id, ')
          ..write('portableId: $portableId, ')
          ..write('name: $name, ')
          ..write('classLevel: $classLevel, ')
          ..write('stream: $stream, ')
          ..write('language: $language, ')
          ..write('iconKey: $iconKey, ')
          ..write('color: $color, ')
          ..write('subjectFamily: $subjectFamily, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $StudyBooksTable extends StudyBooks
    with TableInfo<$StudyBooksTable, StudyBookRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StudyBooksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _environmentIdMeta = const VerificationMeta(
    'environmentId',
  );
  @override
  late final GeneratedColumn<String> environmentId = GeneratedColumn<String>(
    'environment_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _portableIdMeta = const VerificationMeta(
    'portableId',
  );
  @override
  late final GeneratedColumn<String> portableId = GeneratedColumn<String>(
    'portable_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _subjectIdMeta = const VerificationMeta(
    'subjectId',
  );
  @override
  late final GeneratedColumn<String> subjectId = GeneratedColumn<String>(
    'subject_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _authorMeta = const VerificationMeta('author');
  @override
  late final GeneratedColumn<String> author = GeneratedColumn<String>(
    'author',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _editionMeta = const VerificationMeta(
    'edition',
  );
  @override
  late final GeneratedColumn<String> edition = GeneratedColumn<String>(
    'edition',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _publisherMeta = const VerificationMeta(
    'publisher',
  );
  @override
  late final GeneratedColumn<String> publisher = GeneratedColumn<String>(
    'publisher',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _yearMeta = const VerificationMeta('year');
  @override
  late final GeneratedColumn<int> year = GeneratedColumn<int>(
    'year',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _totalPagesMeta = const VerificationMeta(
    'totalPages',
  );
  @override
  late final GeneratedColumn<int> totalPages = GeneratedColumn<int>(
    'total_pages',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    environmentId,
    userId,
    id,
    portableId,
    subjectId,
    title,
    author,
    edition,
    publisher,
    year,
    totalPages,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'study_books';
  @override
  VerificationContext validateIntegrity(
    Insertable<StudyBookRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('environment_id')) {
      context.handle(
        _environmentIdMeta,
        environmentId.isAcceptableOrUnknown(
          data['environment_id']!,
          _environmentIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_environmentIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('portable_id')) {
      context.handle(
        _portableIdMeta,
        portableId.isAcceptableOrUnknown(data['portable_id']!, _portableIdMeta),
      );
    } else if (isInserting) {
      context.missing(_portableIdMeta);
    }
    if (data.containsKey('subject_id')) {
      context.handle(
        _subjectIdMeta,
        subjectId.isAcceptableOrUnknown(data['subject_id']!, _subjectIdMeta),
      );
    } else if (isInserting) {
      context.missing(_subjectIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('author')) {
      context.handle(
        _authorMeta,
        author.isAcceptableOrUnknown(data['author']!, _authorMeta),
      );
    }
    if (data.containsKey('edition')) {
      context.handle(
        _editionMeta,
        edition.isAcceptableOrUnknown(data['edition']!, _editionMeta),
      );
    }
    if (data.containsKey('publisher')) {
      context.handle(
        _publisherMeta,
        publisher.isAcceptableOrUnknown(data['publisher']!, _publisherMeta),
      );
    }
    if (data.containsKey('year')) {
      context.handle(
        _yearMeta,
        year.isAcceptableOrUnknown(data['year']!, _yearMeta),
      );
    }
    if (data.containsKey('total_pages')) {
      context.handle(
        _totalPagesMeta,
        totalPages.isAcceptableOrUnknown(data['total_pages']!, _totalPagesMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {environmentId, userId, id};
  @override
  StudyBookRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StudyBookRow(
      environmentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}environment_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      portableId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}portable_id'],
      )!,
      subjectId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subject_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      author: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}author'],
      ),
      edition: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}edition'],
      ),
      publisher: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}publisher'],
      ),
      year: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}year'],
      ),
      totalPages: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_pages'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $StudyBooksTable createAlias(String alias) {
    return $StudyBooksTable(attachedDatabase, alias);
  }
}

class StudyBookRow extends DataClass implements Insertable<StudyBookRow> {
  final String environmentId;
  final String userId;
  final String id;
  final String portableId;
  final String subjectId;
  final String title;
  final String? author;
  final String? edition;
  final String? publisher;
  final int? year;
  final int? totalPages;
  final int createdAt;
  final int updatedAt;
  const StudyBookRow({
    required this.environmentId,
    required this.userId,
    required this.id,
    required this.portableId,
    required this.subjectId,
    required this.title,
    this.author,
    this.edition,
    this.publisher,
    this.year,
    this.totalPages,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['environment_id'] = Variable<String>(environmentId);
    map['user_id'] = Variable<String>(userId);
    map['id'] = Variable<String>(id);
    map['portable_id'] = Variable<String>(portableId);
    map['subject_id'] = Variable<String>(subjectId);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || author != null) {
      map['author'] = Variable<String>(author);
    }
    if (!nullToAbsent || edition != null) {
      map['edition'] = Variable<String>(edition);
    }
    if (!nullToAbsent || publisher != null) {
      map['publisher'] = Variable<String>(publisher);
    }
    if (!nullToAbsent || year != null) {
      map['year'] = Variable<int>(year);
    }
    if (!nullToAbsent || totalPages != null) {
      map['total_pages'] = Variable<int>(totalPages);
    }
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  StudyBooksCompanion toCompanion(bool nullToAbsent) {
    return StudyBooksCompanion(
      environmentId: Value(environmentId),
      userId: Value(userId),
      id: Value(id),
      portableId: Value(portableId),
      subjectId: Value(subjectId),
      title: Value(title),
      author: author == null && nullToAbsent
          ? const Value.absent()
          : Value(author),
      edition: edition == null && nullToAbsent
          ? const Value.absent()
          : Value(edition),
      publisher: publisher == null && nullToAbsent
          ? const Value.absent()
          : Value(publisher),
      year: year == null && nullToAbsent ? const Value.absent() : Value(year),
      totalPages: totalPages == null && nullToAbsent
          ? const Value.absent()
          : Value(totalPages),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory StudyBookRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StudyBookRow(
      environmentId: serializer.fromJson<String>(json['environmentId']),
      userId: serializer.fromJson<String>(json['userId']),
      id: serializer.fromJson<String>(json['id']),
      portableId: serializer.fromJson<String>(json['portableId']),
      subjectId: serializer.fromJson<String>(json['subjectId']),
      title: serializer.fromJson<String>(json['title']),
      author: serializer.fromJson<String?>(json['author']),
      edition: serializer.fromJson<String?>(json['edition']),
      publisher: serializer.fromJson<String?>(json['publisher']),
      year: serializer.fromJson<int?>(json['year']),
      totalPages: serializer.fromJson<int?>(json['totalPages']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'environmentId': serializer.toJson<String>(environmentId),
      'userId': serializer.toJson<String>(userId),
      'id': serializer.toJson<String>(id),
      'portableId': serializer.toJson<String>(portableId),
      'subjectId': serializer.toJson<String>(subjectId),
      'title': serializer.toJson<String>(title),
      'author': serializer.toJson<String?>(author),
      'edition': serializer.toJson<String?>(edition),
      'publisher': serializer.toJson<String?>(publisher),
      'year': serializer.toJson<int?>(year),
      'totalPages': serializer.toJson<int?>(totalPages),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  StudyBookRow copyWith({
    String? environmentId,
    String? userId,
    String? id,
    String? portableId,
    String? subjectId,
    String? title,
    Value<String?> author = const Value.absent(),
    Value<String?> edition = const Value.absent(),
    Value<String?> publisher = const Value.absent(),
    Value<int?> year = const Value.absent(),
    Value<int?> totalPages = const Value.absent(),
    int? createdAt,
    int? updatedAt,
  }) => StudyBookRow(
    environmentId: environmentId ?? this.environmentId,
    userId: userId ?? this.userId,
    id: id ?? this.id,
    portableId: portableId ?? this.portableId,
    subjectId: subjectId ?? this.subjectId,
    title: title ?? this.title,
    author: author.present ? author.value : this.author,
    edition: edition.present ? edition.value : this.edition,
    publisher: publisher.present ? publisher.value : this.publisher,
    year: year.present ? year.value : this.year,
    totalPages: totalPages.present ? totalPages.value : this.totalPages,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  StudyBookRow copyWithCompanion(StudyBooksCompanion data) {
    return StudyBookRow(
      environmentId: data.environmentId.present
          ? data.environmentId.value
          : this.environmentId,
      userId: data.userId.present ? data.userId.value : this.userId,
      id: data.id.present ? data.id.value : this.id,
      portableId: data.portableId.present
          ? data.portableId.value
          : this.portableId,
      subjectId: data.subjectId.present ? data.subjectId.value : this.subjectId,
      title: data.title.present ? data.title.value : this.title,
      author: data.author.present ? data.author.value : this.author,
      edition: data.edition.present ? data.edition.value : this.edition,
      publisher: data.publisher.present ? data.publisher.value : this.publisher,
      year: data.year.present ? data.year.value : this.year,
      totalPages: data.totalPages.present
          ? data.totalPages.value
          : this.totalPages,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StudyBookRow(')
          ..write('environmentId: $environmentId, ')
          ..write('userId: $userId, ')
          ..write('id: $id, ')
          ..write('portableId: $portableId, ')
          ..write('subjectId: $subjectId, ')
          ..write('title: $title, ')
          ..write('author: $author, ')
          ..write('edition: $edition, ')
          ..write('publisher: $publisher, ')
          ..write('year: $year, ')
          ..write('totalPages: $totalPages, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    environmentId,
    userId,
    id,
    portableId,
    subjectId,
    title,
    author,
    edition,
    publisher,
    year,
    totalPages,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StudyBookRow &&
          other.environmentId == this.environmentId &&
          other.userId == this.userId &&
          other.id == this.id &&
          other.portableId == this.portableId &&
          other.subjectId == this.subjectId &&
          other.title == this.title &&
          other.author == this.author &&
          other.edition == this.edition &&
          other.publisher == this.publisher &&
          other.year == this.year &&
          other.totalPages == this.totalPages &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class StudyBooksCompanion extends UpdateCompanion<StudyBookRow> {
  final Value<String> environmentId;
  final Value<String> userId;
  final Value<String> id;
  final Value<String> portableId;
  final Value<String> subjectId;
  final Value<String> title;
  final Value<String?> author;
  final Value<String?> edition;
  final Value<String?> publisher;
  final Value<int?> year;
  final Value<int?> totalPages;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const StudyBooksCompanion({
    this.environmentId = const Value.absent(),
    this.userId = const Value.absent(),
    this.id = const Value.absent(),
    this.portableId = const Value.absent(),
    this.subjectId = const Value.absent(),
    this.title = const Value.absent(),
    this.author = const Value.absent(),
    this.edition = const Value.absent(),
    this.publisher = const Value.absent(),
    this.year = const Value.absent(),
    this.totalPages = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StudyBooksCompanion.insert({
    required String environmentId,
    required String userId,
    required String id,
    required String portableId,
    required String subjectId,
    required String title,
    this.author = const Value.absent(),
    this.edition = const Value.absent(),
    this.publisher = const Value.absent(),
    this.year = const Value.absent(),
    this.totalPages = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : environmentId = Value(environmentId),
       userId = Value(userId),
       id = Value(id),
       portableId = Value(portableId),
       subjectId = Value(subjectId),
       title = Value(title),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<StudyBookRow> custom({
    Expression<String>? environmentId,
    Expression<String>? userId,
    Expression<String>? id,
    Expression<String>? portableId,
    Expression<String>? subjectId,
    Expression<String>? title,
    Expression<String>? author,
    Expression<String>? edition,
    Expression<String>? publisher,
    Expression<int>? year,
    Expression<int>? totalPages,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (environmentId != null) 'environment_id': environmentId,
      if (userId != null) 'user_id': userId,
      if (id != null) 'id': id,
      if (portableId != null) 'portable_id': portableId,
      if (subjectId != null) 'subject_id': subjectId,
      if (title != null) 'title': title,
      if (author != null) 'author': author,
      if (edition != null) 'edition': edition,
      if (publisher != null) 'publisher': publisher,
      if (year != null) 'year': year,
      if (totalPages != null) 'total_pages': totalPages,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StudyBooksCompanion copyWith({
    Value<String>? environmentId,
    Value<String>? userId,
    Value<String>? id,
    Value<String>? portableId,
    Value<String>? subjectId,
    Value<String>? title,
    Value<String?>? author,
    Value<String?>? edition,
    Value<String?>? publisher,
    Value<int?>? year,
    Value<int?>? totalPages,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return StudyBooksCompanion(
      environmentId: environmentId ?? this.environmentId,
      userId: userId ?? this.userId,
      id: id ?? this.id,
      portableId: portableId ?? this.portableId,
      subjectId: subjectId ?? this.subjectId,
      title: title ?? this.title,
      author: author ?? this.author,
      edition: edition ?? this.edition,
      publisher: publisher ?? this.publisher,
      year: year ?? this.year,
      totalPages: totalPages ?? this.totalPages,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (environmentId.present) {
      map['environment_id'] = Variable<String>(environmentId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (portableId.present) {
      map['portable_id'] = Variable<String>(portableId.value);
    }
    if (subjectId.present) {
      map['subject_id'] = Variable<String>(subjectId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (author.present) {
      map['author'] = Variable<String>(author.value);
    }
    if (edition.present) {
      map['edition'] = Variable<String>(edition.value);
    }
    if (publisher.present) {
      map['publisher'] = Variable<String>(publisher.value);
    }
    if (year.present) {
      map['year'] = Variable<int>(year.value);
    }
    if (totalPages.present) {
      map['total_pages'] = Variable<int>(totalPages.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StudyBooksCompanion(')
          ..write('environmentId: $environmentId, ')
          ..write('userId: $userId, ')
          ..write('id: $id, ')
          ..write('portableId: $portableId, ')
          ..write('subjectId: $subjectId, ')
          ..write('title: $title, ')
          ..write('author: $author, ')
          ..write('edition: $edition, ')
          ..write('publisher: $publisher, ')
          ..write('year: $year, ')
          ..write('totalPages: $totalPages, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $StudyUnitsTable extends StudyUnits
    with TableInfo<$StudyUnitsTable, StudyUnitRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StudyUnitsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _environmentIdMeta = const VerificationMeta(
    'environmentId',
  );
  @override
  late final GeneratedColumn<String> environmentId = GeneratedColumn<String>(
    'environment_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _portableIdMeta = const VerificationMeta(
    'portableId',
  );
  @override
  late final GeneratedColumn<String> portableId = GeneratedColumn<String>(
    'portable_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  @override
  late final GeneratedColumn<String> bookId = GeneratedColumn<String>(
    'book_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    environmentId,
    userId,
    id,
    portableId,
    bookId,
    title,
    position,
    description,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'study_units';
  @override
  VerificationContext validateIntegrity(
    Insertable<StudyUnitRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('environment_id')) {
      context.handle(
        _environmentIdMeta,
        environmentId.isAcceptableOrUnknown(
          data['environment_id']!,
          _environmentIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_environmentIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('portable_id')) {
      context.handle(
        _portableIdMeta,
        portableId.isAcceptableOrUnknown(data['portable_id']!, _portableIdMeta),
      );
    } else if (isInserting) {
      context.missing(_portableIdMeta);
    }
    if (data.containsKey('book_id')) {
      context.handle(
        _bookIdMeta,
        bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bookIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {environmentId, userId, id};
  @override
  StudyUnitRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StudyUnitRow(
      environmentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}environment_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      portableId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}portable_id'],
      )!,
      bookId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}book_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
    );
  }

  @override
  $StudyUnitsTable createAlias(String alias) {
    return $StudyUnitsTable(attachedDatabase, alias);
  }
}

class StudyUnitRow extends DataClass implements Insertable<StudyUnitRow> {
  final String environmentId;
  final String userId;
  final String id;
  final String portableId;
  final String bookId;
  final String title;
  final int position;
  final String? description;
  const StudyUnitRow({
    required this.environmentId,
    required this.userId,
    required this.id,
    required this.portableId,
    required this.bookId,
    required this.title,
    required this.position,
    this.description,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['environment_id'] = Variable<String>(environmentId);
    map['user_id'] = Variable<String>(userId);
    map['id'] = Variable<String>(id);
    map['portable_id'] = Variable<String>(portableId);
    map['book_id'] = Variable<String>(bookId);
    map['title'] = Variable<String>(title);
    map['position'] = Variable<int>(position);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    return map;
  }

  StudyUnitsCompanion toCompanion(bool nullToAbsent) {
    return StudyUnitsCompanion(
      environmentId: Value(environmentId),
      userId: Value(userId),
      id: Value(id),
      portableId: Value(portableId),
      bookId: Value(bookId),
      title: Value(title),
      position: Value(position),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
    );
  }

  factory StudyUnitRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StudyUnitRow(
      environmentId: serializer.fromJson<String>(json['environmentId']),
      userId: serializer.fromJson<String>(json['userId']),
      id: serializer.fromJson<String>(json['id']),
      portableId: serializer.fromJson<String>(json['portableId']),
      bookId: serializer.fromJson<String>(json['bookId']),
      title: serializer.fromJson<String>(json['title']),
      position: serializer.fromJson<int>(json['position']),
      description: serializer.fromJson<String?>(json['description']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'environmentId': serializer.toJson<String>(environmentId),
      'userId': serializer.toJson<String>(userId),
      'id': serializer.toJson<String>(id),
      'portableId': serializer.toJson<String>(portableId),
      'bookId': serializer.toJson<String>(bookId),
      'title': serializer.toJson<String>(title),
      'position': serializer.toJson<int>(position),
      'description': serializer.toJson<String?>(description),
    };
  }

  StudyUnitRow copyWith({
    String? environmentId,
    String? userId,
    String? id,
    String? portableId,
    String? bookId,
    String? title,
    int? position,
    Value<String?> description = const Value.absent(),
  }) => StudyUnitRow(
    environmentId: environmentId ?? this.environmentId,
    userId: userId ?? this.userId,
    id: id ?? this.id,
    portableId: portableId ?? this.portableId,
    bookId: bookId ?? this.bookId,
    title: title ?? this.title,
    position: position ?? this.position,
    description: description.present ? description.value : this.description,
  );
  StudyUnitRow copyWithCompanion(StudyUnitsCompanion data) {
    return StudyUnitRow(
      environmentId: data.environmentId.present
          ? data.environmentId.value
          : this.environmentId,
      userId: data.userId.present ? data.userId.value : this.userId,
      id: data.id.present ? data.id.value : this.id,
      portableId: data.portableId.present
          ? data.portableId.value
          : this.portableId,
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      title: data.title.present ? data.title.value : this.title,
      position: data.position.present ? data.position.value : this.position,
      description: data.description.present
          ? data.description.value
          : this.description,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StudyUnitRow(')
          ..write('environmentId: $environmentId, ')
          ..write('userId: $userId, ')
          ..write('id: $id, ')
          ..write('portableId: $portableId, ')
          ..write('bookId: $bookId, ')
          ..write('title: $title, ')
          ..write('position: $position, ')
          ..write('description: $description')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    environmentId,
    userId,
    id,
    portableId,
    bookId,
    title,
    position,
    description,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StudyUnitRow &&
          other.environmentId == this.environmentId &&
          other.userId == this.userId &&
          other.id == this.id &&
          other.portableId == this.portableId &&
          other.bookId == this.bookId &&
          other.title == this.title &&
          other.position == this.position &&
          other.description == this.description);
}

class StudyUnitsCompanion extends UpdateCompanion<StudyUnitRow> {
  final Value<String> environmentId;
  final Value<String> userId;
  final Value<String> id;
  final Value<String> portableId;
  final Value<String> bookId;
  final Value<String> title;
  final Value<int> position;
  final Value<String?> description;
  final Value<int> rowid;
  const StudyUnitsCompanion({
    this.environmentId = const Value.absent(),
    this.userId = const Value.absent(),
    this.id = const Value.absent(),
    this.portableId = const Value.absent(),
    this.bookId = const Value.absent(),
    this.title = const Value.absent(),
    this.position = const Value.absent(),
    this.description = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StudyUnitsCompanion.insert({
    required String environmentId,
    required String userId,
    required String id,
    required String portableId,
    required String bookId,
    required String title,
    required int position,
    this.description = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : environmentId = Value(environmentId),
       userId = Value(userId),
       id = Value(id),
       portableId = Value(portableId),
       bookId = Value(bookId),
       title = Value(title),
       position = Value(position);
  static Insertable<StudyUnitRow> custom({
    Expression<String>? environmentId,
    Expression<String>? userId,
    Expression<String>? id,
    Expression<String>? portableId,
    Expression<String>? bookId,
    Expression<String>? title,
    Expression<int>? position,
    Expression<String>? description,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (environmentId != null) 'environment_id': environmentId,
      if (userId != null) 'user_id': userId,
      if (id != null) 'id': id,
      if (portableId != null) 'portable_id': portableId,
      if (bookId != null) 'book_id': bookId,
      if (title != null) 'title': title,
      if (position != null) 'position': position,
      if (description != null) 'description': description,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StudyUnitsCompanion copyWith({
    Value<String>? environmentId,
    Value<String>? userId,
    Value<String>? id,
    Value<String>? portableId,
    Value<String>? bookId,
    Value<String>? title,
    Value<int>? position,
    Value<String?>? description,
    Value<int>? rowid,
  }) {
    return StudyUnitsCompanion(
      environmentId: environmentId ?? this.environmentId,
      userId: userId ?? this.userId,
      id: id ?? this.id,
      portableId: portableId ?? this.portableId,
      bookId: bookId ?? this.bookId,
      title: title ?? this.title,
      position: position ?? this.position,
      description: description ?? this.description,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (environmentId.present) {
      map['environment_id'] = Variable<String>(environmentId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (portableId.present) {
      map['portable_id'] = Variable<String>(portableId.value);
    }
    if (bookId.present) {
      map['book_id'] = Variable<String>(bookId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StudyUnitsCompanion(')
          ..write('environmentId: $environmentId, ')
          ..write('userId: $userId, ')
          ..write('id: $id, ')
          ..write('portableId: $portableId, ')
          ..write('bookId: $bookId, ')
          ..write('title: $title, ')
          ..write('position: $position, ')
          ..write('description: $description, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $StudyChaptersTable extends StudyChapters
    with TableInfo<$StudyChaptersTable, StudyChapterRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StudyChaptersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _environmentIdMeta = const VerificationMeta(
    'environmentId',
  );
  @override
  late final GeneratedColumn<String> environmentId = GeneratedColumn<String>(
    'environment_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _portableIdMeta = const VerificationMeta(
    'portableId',
  );
  @override
  late final GeneratedColumn<String> portableId = GeneratedColumn<String>(
    'portable_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _unitIdMeta = const VerificationMeta('unitId');
  @override
  late final GeneratedColumn<String> unitId = GeneratedColumn<String>(
    'unit_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isImplicitMeta = const VerificationMeta(
    'isImplicit',
  );
  @override
  late final GeneratedColumn<bool> isImplicit = GeneratedColumn<bool>(
    'is_implicit',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_implicit" IN (0, 1))',
    ),
  );
  static const VerificationMeta _pageStartMeta = const VerificationMeta(
    'pageStart',
  );
  @override
  late final GeneratedColumn<int> pageStart = GeneratedColumn<int>(
    'page_start',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pageEndMeta = const VerificationMeta(
    'pageEnd',
  );
  @override
  late final GeneratedColumn<int> pageEnd = GeneratedColumn<int>(
    'page_end',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    environmentId,
    userId,
    id,
    portableId,
    unitId,
    title,
    position,
    isImplicit,
    pageStart,
    pageEnd,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'study_chapters';
  @override
  VerificationContext validateIntegrity(
    Insertable<StudyChapterRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('environment_id')) {
      context.handle(
        _environmentIdMeta,
        environmentId.isAcceptableOrUnknown(
          data['environment_id']!,
          _environmentIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_environmentIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('portable_id')) {
      context.handle(
        _portableIdMeta,
        portableId.isAcceptableOrUnknown(data['portable_id']!, _portableIdMeta),
      );
    } else if (isInserting) {
      context.missing(_portableIdMeta);
    }
    if (data.containsKey('unit_id')) {
      context.handle(
        _unitIdMeta,
        unitId.isAcceptableOrUnknown(data['unit_id']!, _unitIdMeta),
      );
    } else if (isInserting) {
      context.missing(_unitIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('is_implicit')) {
      context.handle(
        _isImplicitMeta,
        isImplicit.isAcceptableOrUnknown(data['is_implicit']!, _isImplicitMeta),
      );
    } else if (isInserting) {
      context.missing(_isImplicitMeta);
    }
    if (data.containsKey('page_start')) {
      context.handle(
        _pageStartMeta,
        pageStart.isAcceptableOrUnknown(data['page_start']!, _pageStartMeta),
      );
    }
    if (data.containsKey('page_end')) {
      context.handle(
        _pageEndMeta,
        pageEnd.isAcceptableOrUnknown(data['page_end']!, _pageEndMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {environmentId, userId, id};
  @override
  StudyChapterRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StudyChapterRow(
      environmentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}environment_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      portableId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}portable_id'],
      )!,
      unitId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      isImplicit: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_implicit'],
      )!,
      pageStart: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}page_start'],
      ),
      pageEnd: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}page_end'],
      ),
    );
  }

  @override
  $StudyChaptersTable createAlias(String alias) {
    return $StudyChaptersTable(attachedDatabase, alias);
  }
}

class StudyChapterRow extends DataClass implements Insertable<StudyChapterRow> {
  final String environmentId;
  final String userId;
  final String id;
  final String portableId;
  final String unitId;
  final String title;
  final int position;
  final bool isImplicit;
  final int? pageStart;
  final int? pageEnd;
  const StudyChapterRow({
    required this.environmentId,
    required this.userId,
    required this.id,
    required this.portableId,
    required this.unitId,
    required this.title,
    required this.position,
    required this.isImplicit,
    this.pageStart,
    this.pageEnd,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['environment_id'] = Variable<String>(environmentId);
    map['user_id'] = Variable<String>(userId);
    map['id'] = Variable<String>(id);
    map['portable_id'] = Variable<String>(portableId);
    map['unit_id'] = Variable<String>(unitId);
    map['title'] = Variable<String>(title);
    map['position'] = Variable<int>(position);
    map['is_implicit'] = Variable<bool>(isImplicit);
    if (!nullToAbsent || pageStart != null) {
      map['page_start'] = Variable<int>(pageStart);
    }
    if (!nullToAbsent || pageEnd != null) {
      map['page_end'] = Variable<int>(pageEnd);
    }
    return map;
  }

  StudyChaptersCompanion toCompanion(bool nullToAbsent) {
    return StudyChaptersCompanion(
      environmentId: Value(environmentId),
      userId: Value(userId),
      id: Value(id),
      portableId: Value(portableId),
      unitId: Value(unitId),
      title: Value(title),
      position: Value(position),
      isImplicit: Value(isImplicit),
      pageStart: pageStart == null && nullToAbsent
          ? const Value.absent()
          : Value(pageStart),
      pageEnd: pageEnd == null && nullToAbsent
          ? const Value.absent()
          : Value(pageEnd),
    );
  }

  factory StudyChapterRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StudyChapterRow(
      environmentId: serializer.fromJson<String>(json['environmentId']),
      userId: serializer.fromJson<String>(json['userId']),
      id: serializer.fromJson<String>(json['id']),
      portableId: serializer.fromJson<String>(json['portableId']),
      unitId: serializer.fromJson<String>(json['unitId']),
      title: serializer.fromJson<String>(json['title']),
      position: serializer.fromJson<int>(json['position']),
      isImplicit: serializer.fromJson<bool>(json['isImplicit']),
      pageStart: serializer.fromJson<int?>(json['pageStart']),
      pageEnd: serializer.fromJson<int?>(json['pageEnd']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'environmentId': serializer.toJson<String>(environmentId),
      'userId': serializer.toJson<String>(userId),
      'id': serializer.toJson<String>(id),
      'portableId': serializer.toJson<String>(portableId),
      'unitId': serializer.toJson<String>(unitId),
      'title': serializer.toJson<String>(title),
      'position': serializer.toJson<int>(position),
      'isImplicit': serializer.toJson<bool>(isImplicit),
      'pageStart': serializer.toJson<int?>(pageStart),
      'pageEnd': serializer.toJson<int?>(pageEnd),
    };
  }

  StudyChapterRow copyWith({
    String? environmentId,
    String? userId,
    String? id,
    String? portableId,
    String? unitId,
    String? title,
    int? position,
    bool? isImplicit,
    Value<int?> pageStart = const Value.absent(),
    Value<int?> pageEnd = const Value.absent(),
  }) => StudyChapterRow(
    environmentId: environmentId ?? this.environmentId,
    userId: userId ?? this.userId,
    id: id ?? this.id,
    portableId: portableId ?? this.portableId,
    unitId: unitId ?? this.unitId,
    title: title ?? this.title,
    position: position ?? this.position,
    isImplicit: isImplicit ?? this.isImplicit,
    pageStart: pageStart.present ? pageStart.value : this.pageStart,
    pageEnd: pageEnd.present ? pageEnd.value : this.pageEnd,
  );
  StudyChapterRow copyWithCompanion(StudyChaptersCompanion data) {
    return StudyChapterRow(
      environmentId: data.environmentId.present
          ? data.environmentId.value
          : this.environmentId,
      userId: data.userId.present ? data.userId.value : this.userId,
      id: data.id.present ? data.id.value : this.id,
      portableId: data.portableId.present
          ? data.portableId.value
          : this.portableId,
      unitId: data.unitId.present ? data.unitId.value : this.unitId,
      title: data.title.present ? data.title.value : this.title,
      position: data.position.present ? data.position.value : this.position,
      isImplicit: data.isImplicit.present
          ? data.isImplicit.value
          : this.isImplicit,
      pageStart: data.pageStart.present ? data.pageStart.value : this.pageStart,
      pageEnd: data.pageEnd.present ? data.pageEnd.value : this.pageEnd,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StudyChapterRow(')
          ..write('environmentId: $environmentId, ')
          ..write('userId: $userId, ')
          ..write('id: $id, ')
          ..write('portableId: $portableId, ')
          ..write('unitId: $unitId, ')
          ..write('title: $title, ')
          ..write('position: $position, ')
          ..write('isImplicit: $isImplicit, ')
          ..write('pageStart: $pageStart, ')
          ..write('pageEnd: $pageEnd')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    environmentId,
    userId,
    id,
    portableId,
    unitId,
    title,
    position,
    isImplicit,
    pageStart,
    pageEnd,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StudyChapterRow &&
          other.environmentId == this.environmentId &&
          other.userId == this.userId &&
          other.id == this.id &&
          other.portableId == this.portableId &&
          other.unitId == this.unitId &&
          other.title == this.title &&
          other.position == this.position &&
          other.isImplicit == this.isImplicit &&
          other.pageStart == this.pageStart &&
          other.pageEnd == this.pageEnd);
}

class StudyChaptersCompanion extends UpdateCompanion<StudyChapterRow> {
  final Value<String> environmentId;
  final Value<String> userId;
  final Value<String> id;
  final Value<String> portableId;
  final Value<String> unitId;
  final Value<String> title;
  final Value<int> position;
  final Value<bool> isImplicit;
  final Value<int?> pageStart;
  final Value<int?> pageEnd;
  final Value<int> rowid;
  const StudyChaptersCompanion({
    this.environmentId = const Value.absent(),
    this.userId = const Value.absent(),
    this.id = const Value.absent(),
    this.portableId = const Value.absent(),
    this.unitId = const Value.absent(),
    this.title = const Value.absent(),
    this.position = const Value.absent(),
    this.isImplicit = const Value.absent(),
    this.pageStart = const Value.absent(),
    this.pageEnd = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StudyChaptersCompanion.insert({
    required String environmentId,
    required String userId,
    required String id,
    required String portableId,
    required String unitId,
    required String title,
    required int position,
    required bool isImplicit,
    this.pageStart = const Value.absent(),
    this.pageEnd = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : environmentId = Value(environmentId),
       userId = Value(userId),
       id = Value(id),
       portableId = Value(portableId),
       unitId = Value(unitId),
       title = Value(title),
       position = Value(position),
       isImplicit = Value(isImplicit);
  static Insertable<StudyChapterRow> custom({
    Expression<String>? environmentId,
    Expression<String>? userId,
    Expression<String>? id,
    Expression<String>? portableId,
    Expression<String>? unitId,
    Expression<String>? title,
    Expression<int>? position,
    Expression<bool>? isImplicit,
    Expression<int>? pageStart,
    Expression<int>? pageEnd,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (environmentId != null) 'environment_id': environmentId,
      if (userId != null) 'user_id': userId,
      if (id != null) 'id': id,
      if (portableId != null) 'portable_id': portableId,
      if (unitId != null) 'unit_id': unitId,
      if (title != null) 'title': title,
      if (position != null) 'position': position,
      if (isImplicit != null) 'is_implicit': isImplicit,
      if (pageStart != null) 'page_start': pageStart,
      if (pageEnd != null) 'page_end': pageEnd,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StudyChaptersCompanion copyWith({
    Value<String>? environmentId,
    Value<String>? userId,
    Value<String>? id,
    Value<String>? portableId,
    Value<String>? unitId,
    Value<String>? title,
    Value<int>? position,
    Value<bool>? isImplicit,
    Value<int?>? pageStart,
    Value<int?>? pageEnd,
    Value<int>? rowid,
  }) {
    return StudyChaptersCompanion(
      environmentId: environmentId ?? this.environmentId,
      userId: userId ?? this.userId,
      id: id ?? this.id,
      portableId: portableId ?? this.portableId,
      unitId: unitId ?? this.unitId,
      title: title ?? this.title,
      position: position ?? this.position,
      isImplicit: isImplicit ?? this.isImplicit,
      pageStart: pageStart ?? this.pageStart,
      pageEnd: pageEnd ?? this.pageEnd,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (environmentId.present) {
      map['environment_id'] = Variable<String>(environmentId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (portableId.present) {
      map['portable_id'] = Variable<String>(portableId.value);
    }
    if (unitId.present) {
      map['unit_id'] = Variable<String>(unitId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (isImplicit.present) {
      map['is_implicit'] = Variable<bool>(isImplicit.value);
    }
    if (pageStart.present) {
      map['page_start'] = Variable<int>(pageStart.value);
    }
    if (pageEnd.present) {
      map['page_end'] = Variable<int>(pageEnd.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StudyChaptersCompanion(')
          ..write('environmentId: $environmentId, ')
          ..write('userId: $userId, ')
          ..write('id: $id, ')
          ..write('portableId: $portableId, ')
          ..write('unitId: $unitId, ')
          ..write('title: $title, ')
          ..write('position: $position, ')
          ..write('isImplicit: $isImplicit, ')
          ..write('pageStart: $pageStart, ')
          ..write('pageEnd: $pageEnd, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $StudyLessonsTable extends StudyLessons
    with TableInfo<$StudyLessonsTable, StudyLessonRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StudyLessonsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _environmentIdMeta = const VerificationMeta(
    'environmentId',
  );
  @override
  late final GeneratedColumn<String> environmentId = GeneratedColumn<String>(
    'environment_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _portableIdMeta = const VerificationMeta(
    'portableId',
  );
  @override
  late final GeneratedColumn<String> portableId = GeneratedColumn<String>(
    'portable_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _chapterIdMeta = const VerificationMeta(
    'chapterId',
  );
  @override
  late final GeneratedColumn<String> chapterId = GeneratedColumn<String>(
    'chapter_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pageStartMeta = const VerificationMeta(
    'pageStart',
  );
  @override
  late final GeneratedColumn<int> pageStart = GeneratedColumn<int>(
    'page_start',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pageEndMeta = const VerificationMeta(
    'pageEnd',
  );
  @override
  late final GeneratedColumn<int> pageEnd = GeneratedColumn<int>(
    'page_end',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _contentMeta = const VerificationMeta(
    'content',
  );
  @override
  late final GeneratedColumn<String> content = GeneratedColumn<String>(
    'content',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _topicKeysJsonMeta = const VerificationMeta(
    'topicKeysJson',
  );
  @override
  late final GeneratedColumn<String> topicKeysJson = GeneratedColumn<String>(
    'topic_keys_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pageSegmentsJsonMeta = const VerificationMeta(
    'pageSegmentsJson',
  );
  @override
  late final GeneratedColumn<String> pageSegmentsJson = GeneratedColumn<String>(
    'page_segments_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _partsJsonMeta = const VerificationMeta(
    'partsJson',
  );
  @override
  late final GeneratedColumn<String> partsJson = GeneratedColumn<String>(
    'parts_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _contentVersionMeta = const VerificationMeta(
    'contentVersion',
  );
  @override
  late final GeneratedColumn<int> contentVersion = GeneratedColumn<int>(
    'content_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _externalIdMeta = const VerificationMeta(
    'externalId',
  );
  @override
  late final GeneratedColumn<String> externalId = GeneratedColumn<String>(
    'external_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _completedAtMeta = const VerificationMeta(
    'completedAt',
  );
  @override
  late final GeneratedColumn<int> completedAt = GeneratedColumn<int>(
    'completed_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    environmentId,
    userId,
    id,
    portableId,
    chapterId,
    title,
    position,
    pageStart,
    pageEnd,
    content,
    topicKeysJson,
    pageSegmentsJson,
    partsJson,
    contentVersion,
    externalId,
    revision,
    completedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'study_lessons';
  @override
  VerificationContext validateIntegrity(
    Insertable<StudyLessonRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('environment_id')) {
      context.handle(
        _environmentIdMeta,
        environmentId.isAcceptableOrUnknown(
          data['environment_id']!,
          _environmentIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_environmentIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('portable_id')) {
      context.handle(
        _portableIdMeta,
        portableId.isAcceptableOrUnknown(data['portable_id']!, _portableIdMeta),
      );
    } else if (isInserting) {
      context.missing(_portableIdMeta);
    }
    if (data.containsKey('chapter_id')) {
      context.handle(
        _chapterIdMeta,
        chapterId.isAcceptableOrUnknown(data['chapter_id']!, _chapterIdMeta),
      );
    } else if (isInserting) {
      context.missing(_chapterIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('page_start')) {
      context.handle(
        _pageStartMeta,
        pageStart.isAcceptableOrUnknown(data['page_start']!, _pageStartMeta),
      );
    }
    if (data.containsKey('page_end')) {
      context.handle(
        _pageEndMeta,
        pageEnd.isAcceptableOrUnknown(data['page_end']!, _pageEndMeta),
      );
    }
    if (data.containsKey('content')) {
      context.handle(
        _contentMeta,
        content.isAcceptableOrUnknown(data['content']!, _contentMeta),
      );
    } else if (isInserting) {
      context.missing(_contentMeta);
    }
    if (data.containsKey('topic_keys_json')) {
      context.handle(
        _topicKeysJsonMeta,
        topicKeysJson.isAcceptableOrUnknown(
          data['topic_keys_json']!,
          _topicKeysJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_topicKeysJsonMeta);
    }
    if (data.containsKey('page_segments_json')) {
      context.handle(
        _pageSegmentsJsonMeta,
        pageSegmentsJson.isAcceptableOrUnknown(
          data['page_segments_json']!,
          _pageSegmentsJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_pageSegmentsJsonMeta);
    }
    if (data.containsKey('parts_json')) {
      context.handle(
        _partsJsonMeta,
        partsJson.isAcceptableOrUnknown(data['parts_json']!, _partsJsonMeta),
      );
    }
    if (data.containsKey('content_version')) {
      context.handle(
        _contentVersionMeta,
        contentVersion.isAcceptableOrUnknown(
          data['content_version']!,
          _contentVersionMeta,
        ),
      );
    }
    if (data.containsKey('external_id')) {
      context.handle(
        _externalIdMeta,
        externalId.isAcceptableOrUnknown(data['external_id']!, _externalIdMeta),
      );
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    } else if (isInserting) {
      context.missing(_revisionMeta);
    }
    if (data.containsKey('completed_at')) {
      context.handle(
        _completedAtMeta,
        completedAt.isAcceptableOrUnknown(
          data['completed_at']!,
          _completedAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {environmentId, userId, id};
  @override
  StudyLessonRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StudyLessonRow(
      environmentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}environment_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      portableId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}portable_id'],
      )!,
      chapterId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chapter_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      pageStart: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}page_start'],
      ),
      pageEnd: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}page_end'],
      ),
      content: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content'],
      )!,
      topicKeysJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}topic_keys_json'],
      )!,
      pageSegmentsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}page_segments_json'],
      )!,
      partsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parts_json'],
      )!,
      contentVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}content_version'],
      )!,
      externalId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}external_id'],
      ),
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      completedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}completed_at'],
      ),
    );
  }

  @override
  $StudyLessonsTable createAlias(String alias) {
    return $StudyLessonsTable(attachedDatabase, alias);
  }
}

class StudyLessonRow extends DataClass implements Insertable<StudyLessonRow> {
  final String environmentId;
  final String userId;
  final String id;
  final String portableId;
  final String chapterId;
  final String title;
  final int position;
  final int? pageStart;
  final int? pageEnd;
  final String content;
  final String topicKeysJson;
  final String pageSegmentsJson;

  /// Ordered lesson parts from the shared contract; '[]' on a plain lesson.
  final String partsJson;
  final int contentVersion;

  /// The student's own identifier for this lesson, when their file carried one.
  final String? externalId;
  final int revision;
  final int? completedAt;
  const StudyLessonRow({
    required this.environmentId,
    required this.userId,
    required this.id,
    required this.portableId,
    required this.chapterId,
    required this.title,
    required this.position,
    this.pageStart,
    this.pageEnd,
    required this.content,
    required this.topicKeysJson,
    required this.pageSegmentsJson,
    required this.partsJson,
    required this.contentVersion,
    this.externalId,
    required this.revision,
    this.completedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['environment_id'] = Variable<String>(environmentId);
    map['user_id'] = Variable<String>(userId);
    map['id'] = Variable<String>(id);
    map['portable_id'] = Variable<String>(portableId);
    map['chapter_id'] = Variable<String>(chapterId);
    map['title'] = Variable<String>(title);
    map['position'] = Variable<int>(position);
    if (!nullToAbsent || pageStart != null) {
      map['page_start'] = Variable<int>(pageStart);
    }
    if (!nullToAbsent || pageEnd != null) {
      map['page_end'] = Variable<int>(pageEnd);
    }
    map['content'] = Variable<String>(content);
    map['topic_keys_json'] = Variable<String>(topicKeysJson);
    map['page_segments_json'] = Variable<String>(pageSegmentsJson);
    map['parts_json'] = Variable<String>(partsJson);
    map['content_version'] = Variable<int>(contentVersion);
    if (!nullToAbsent || externalId != null) {
      map['external_id'] = Variable<String>(externalId);
    }
    map['revision'] = Variable<int>(revision);
    if (!nullToAbsent || completedAt != null) {
      map['completed_at'] = Variable<int>(completedAt);
    }
    return map;
  }

  StudyLessonsCompanion toCompanion(bool nullToAbsent) {
    return StudyLessonsCompanion(
      environmentId: Value(environmentId),
      userId: Value(userId),
      id: Value(id),
      portableId: Value(portableId),
      chapterId: Value(chapterId),
      title: Value(title),
      position: Value(position),
      pageStart: pageStart == null && nullToAbsent
          ? const Value.absent()
          : Value(pageStart),
      pageEnd: pageEnd == null && nullToAbsent
          ? const Value.absent()
          : Value(pageEnd),
      content: Value(content),
      topicKeysJson: Value(topicKeysJson),
      pageSegmentsJson: Value(pageSegmentsJson),
      partsJson: Value(partsJson),
      contentVersion: Value(contentVersion),
      externalId: externalId == null && nullToAbsent
          ? const Value.absent()
          : Value(externalId),
      revision: Value(revision),
      completedAt: completedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(completedAt),
    );
  }

  factory StudyLessonRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StudyLessonRow(
      environmentId: serializer.fromJson<String>(json['environmentId']),
      userId: serializer.fromJson<String>(json['userId']),
      id: serializer.fromJson<String>(json['id']),
      portableId: serializer.fromJson<String>(json['portableId']),
      chapterId: serializer.fromJson<String>(json['chapterId']),
      title: serializer.fromJson<String>(json['title']),
      position: serializer.fromJson<int>(json['position']),
      pageStart: serializer.fromJson<int?>(json['pageStart']),
      pageEnd: serializer.fromJson<int?>(json['pageEnd']),
      content: serializer.fromJson<String>(json['content']),
      topicKeysJson: serializer.fromJson<String>(json['topicKeysJson']),
      pageSegmentsJson: serializer.fromJson<String>(json['pageSegmentsJson']),
      partsJson: serializer.fromJson<String>(json['partsJson']),
      contentVersion: serializer.fromJson<int>(json['contentVersion']),
      externalId: serializer.fromJson<String?>(json['externalId']),
      revision: serializer.fromJson<int>(json['revision']),
      completedAt: serializer.fromJson<int?>(json['completedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'environmentId': serializer.toJson<String>(environmentId),
      'userId': serializer.toJson<String>(userId),
      'id': serializer.toJson<String>(id),
      'portableId': serializer.toJson<String>(portableId),
      'chapterId': serializer.toJson<String>(chapterId),
      'title': serializer.toJson<String>(title),
      'position': serializer.toJson<int>(position),
      'pageStart': serializer.toJson<int?>(pageStart),
      'pageEnd': serializer.toJson<int?>(pageEnd),
      'content': serializer.toJson<String>(content),
      'topicKeysJson': serializer.toJson<String>(topicKeysJson),
      'pageSegmentsJson': serializer.toJson<String>(pageSegmentsJson),
      'partsJson': serializer.toJson<String>(partsJson),
      'contentVersion': serializer.toJson<int>(contentVersion),
      'externalId': serializer.toJson<String?>(externalId),
      'revision': serializer.toJson<int>(revision),
      'completedAt': serializer.toJson<int?>(completedAt),
    };
  }

  StudyLessonRow copyWith({
    String? environmentId,
    String? userId,
    String? id,
    String? portableId,
    String? chapterId,
    String? title,
    int? position,
    Value<int?> pageStart = const Value.absent(),
    Value<int?> pageEnd = const Value.absent(),
    String? content,
    String? topicKeysJson,
    String? pageSegmentsJson,
    String? partsJson,
    int? contentVersion,
    Value<String?> externalId = const Value.absent(),
    int? revision,
    Value<int?> completedAt = const Value.absent(),
  }) => StudyLessonRow(
    environmentId: environmentId ?? this.environmentId,
    userId: userId ?? this.userId,
    id: id ?? this.id,
    portableId: portableId ?? this.portableId,
    chapterId: chapterId ?? this.chapterId,
    title: title ?? this.title,
    position: position ?? this.position,
    pageStart: pageStart.present ? pageStart.value : this.pageStart,
    pageEnd: pageEnd.present ? pageEnd.value : this.pageEnd,
    content: content ?? this.content,
    topicKeysJson: topicKeysJson ?? this.topicKeysJson,
    pageSegmentsJson: pageSegmentsJson ?? this.pageSegmentsJson,
    partsJson: partsJson ?? this.partsJson,
    contentVersion: contentVersion ?? this.contentVersion,
    externalId: externalId.present ? externalId.value : this.externalId,
    revision: revision ?? this.revision,
    completedAt: completedAt.present ? completedAt.value : this.completedAt,
  );
  StudyLessonRow copyWithCompanion(StudyLessonsCompanion data) {
    return StudyLessonRow(
      environmentId: data.environmentId.present
          ? data.environmentId.value
          : this.environmentId,
      userId: data.userId.present ? data.userId.value : this.userId,
      id: data.id.present ? data.id.value : this.id,
      portableId: data.portableId.present
          ? data.portableId.value
          : this.portableId,
      chapterId: data.chapterId.present ? data.chapterId.value : this.chapterId,
      title: data.title.present ? data.title.value : this.title,
      position: data.position.present ? data.position.value : this.position,
      pageStart: data.pageStart.present ? data.pageStart.value : this.pageStart,
      pageEnd: data.pageEnd.present ? data.pageEnd.value : this.pageEnd,
      content: data.content.present ? data.content.value : this.content,
      topicKeysJson: data.topicKeysJson.present
          ? data.topicKeysJson.value
          : this.topicKeysJson,
      pageSegmentsJson: data.pageSegmentsJson.present
          ? data.pageSegmentsJson.value
          : this.pageSegmentsJson,
      partsJson: data.partsJson.present ? data.partsJson.value : this.partsJson,
      contentVersion: data.contentVersion.present
          ? data.contentVersion.value
          : this.contentVersion,
      externalId: data.externalId.present
          ? data.externalId.value
          : this.externalId,
      revision: data.revision.present ? data.revision.value : this.revision,
      completedAt: data.completedAt.present
          ? data.completedAt.value
          : this.completedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StudyLessonRow(')
          ..write('environmentId: $environmentId, ')
          ..write('userId: $userId, ')
          ..write('id: $id, ')
          ..write('portableId: $portableId, ')
          ..write('chapterId: $chapterId, ')
          ..write('title: $title, ')
          ..write('position: $position, ')
          ..write('pageStart: $pageStart, ')
          ..write('pageEnd: $pageEnd, ')
          ..write('content: $content, ')
          ..write('topicKeysJson: $topicKeysJson, ')
          ..write('pageSegmentsJson: $pageSegmentsJson, ')
          ..write('partsJson: $partsJson, ')
          ..write('contentVersion: $contentVersion, ')
          ..write('externalId: $externalId, ')
          ..write('revision: $revision, ')
          ..write('completedAt: $completedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    environmentId,
    userId,
    id,
    portableId,
    chapterId,
    title,
    position,
    pageStart,
    pageEnd,
    content,
    topicKeysJson,
    pageSegmentsJson,
    partsJson,
    contentVersion,
    externalId,
    revision,
    completedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StudyLessonRow &&
          other.environmentId == this.environmentId &&
          other.userId == this.userId &&
          other.id == this.id &&
          other.portableId == this.portableId &&
          other.chapterId == this.chapterId &&
          other.title == this.title &&
          other.position == this.position &&
          other.pageStart == this.pageStart &&
          other.pageEnd == this.pageEnd &&
          other.content == this.content &&
          other.topicKeysJson == this.topicKeysJson &&
          other.pageSegmentsJson == this.pageSegmentsJson &&
          other.partsJson == this.partsJson &&
          other.contentVersion == this.contentVersion &&
          other.externalId == this.externalId &&
          other.revision == this.revision &&
          other.completedAt == this.completedAt);
}

class StudyLessonsCompanion extends UpdateCompanion<StudyLessonRow> {
  final Value<String> environmentId;
  final Value<String> userId;
  final Value<String> id;
  final Value<String> portableId;
  final Value<String> chapterId;
  final Value<String> title;
  final Value<int> position;
  final Value<int?> pageStart;
  final Value<int?> pageEnd;
  final Value<String> content;
  final Value<String> topicKeysJson;
  final Value<String> pageSegmentsJson;
  final Value<String> partsJson;
  final Value<int> contentVersion;
  final Value<String?> externalId;
  final Value<int> revision;
  final Value<int?> completedAt;
  final Value<int> rowid;
  const StudyLessonsCompanion({
    this.environmentId = const Value.absent(),
    this.userId = const Value.absent(),
    this.id = const Value.absent(),
    this.portableId = const Value.absent(),
    this.chapterId = const Value.absent(),
    this.title = const Value.absent(),
    this.position = const Value.absent(),
    this.pageStart = const Value.absent(),
    this.pageEnd = const Value.absent(),
    this.content = const Value.absent(),
    this.topicKeysJson = const Value.absent(),
    this.pageSegmentsJson = const Value.absent(),
    this.partsJson = const Value.absent(),
    this.contentVersion = const Value.absent(),
    this.externalId = const Value.absent(),
    this.revision = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StudyLessonsCompanion.insert({
    required String environmentId,
    required String userId,
    required String id,
    required String portableId,
    required String chapterId,
    required String title,
    required int position,
    this.pageStart = const Value.absent(),
    this.pageEnd = const Value.absent(),
    required String content,
    required String topicKeysJson,
    required String pageSegmentsJson,
    this.partsJson = const Value.absent(),
    this.contentVersion = const Value.absent(),
    this.externalId = const Value.absent(),
    required int revision,
    this.completedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : environmentId = Value(environmentId),
       userId = Value(userId),
       id = Value(id),
       portableId = Value(portableId),
       chapterId = Value(chapterId),
       title = Value(title),
       position = Value(position),
       content = Value(content),
       topicKeysJson = Value(topicKeysJson),
       pageSegmentsJson = Value(pageSegmentsJson),
       revision = Value(revision);
  static Insertable<StudyLessonRow> custom({
    Expression<String>? environmentId,
    Expression<String>? userId,
    Expression<String>? id,
    Expression<String>? portableId,
    Expression<String>? chapterId,
    Expression<String>? title,
    Expression<int>? position,
    Expression<int>? pageStart,
    Expression<int>? pageEnd,
    Expression<String>? content,
    Expression<String>? topicKeysJson,
    Expression<String>? pageSegmentsJson,
    Expression<String>? partsJson,
    Expression<int>? contentVersion,
    Expression<String>? externalId,
    Expression<int>? revision,
    Expression<int>? completedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (environmentId != null) 'environment_id': environmentId,
      if (userId != null) 'user_id': userId,
      if (id != null) 'id': id,
      if (portableId != null) 'portable_id': portableId,
      if (chapterId != null) 'chapter_id': chapterId,
      if (title != null) 'title': title,
      if (position != null) 'position': position,
      if (pageStart != null) 'page_start': pageStart,
      if (pageEnd != null) 'page_end': pageEnd,
      if (content != null) 'content': content,
      if (topicKeysJson != null) 'topic_keys_json': topicKeysJson,
      if (pageSegmentsJson != null) 'page_segments_json': pageSegmentsJson,
      if (partsJson != null) 'parts_json': partsJson,
      if (contentVersion != null) 'content_version': contentVersion,
      if (externalId != null) 'external_id': externalId,
      if (revision != null) 'revision': revision,
      if (completedAt != null) 'completed_at': completedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StudyLessonsCompanion copyWith({
    Value<String>? environmentId,
    Value<String>? userId,
    Value<String>? id,
    Value<String>? portableId,
    Value<String>? chapterId,
    Value<String>? title,
    Value<int>? position,
    Value<int?>? pageStart,
    Value<int?>? pageEnd,
    Value<String>? content,
    Value<String>? topicKeysJson,
    Value<String>? pageSegmentsJson,
    Value<String>? partsJson,
    Value<int>? contentVersion,
    Value<String?>? externalId,
    Value<int>? revision,
    Value<int?>? completedAt,
    Value<int>? rowid,
  }) {
    return StudyLessonsCompanion(
      environmentId: environmentId ?? this.environmentId,
      userId: userId ?? this.userId,
      id: id ?? this.id,
      portableId: portableId ?? this.portableId,
      chapterId: chapterId ?? this.chapterId,
      title: title ?? this.title,
      position: position ?? this.position,
      pageStart: pageStart ?? this.pageStart,
      pageEnd: pageEnd ?? this.pageEnd,
      content: content ?? this.content,
      topicKeysJson: topicKeysJson ?? this.topicKeysJson,
      pageSegmentsJson: pageSegmentsJson ?? this.pageSegmentsJson,
      partsJson: partsJson ?? this.partsJson,
      contentVersion: contentVersion ?? this.contentVersion,
      externalId: externalId ?? this.externalId,
      revision: revision ?? this.revision,
      completedAt: completedAt ?? this.completedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (environmentId.present) {
      map['environment_id'] = Variable<String>(environmentId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (portableId.present) {
      map['portable_id'] = Variable<String>(portableId.value);
    }
    if (chapterId.present) {
      map['chapter_id'] = Variable<String>(chapterId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (pageStart.present) {
      map['page_start'] = Variable<int>(pageStart.value);
    }
    if (pageEnd.present) {
      map['page_end'] = Variable<int>(pageEnd.value);
    }
    if (content.present) {
      map['content'] = Variable<String>(content.value);
    }
    if (topicKeysJson.present) {
      map['topic_keys_json'] = Variable<String>(topicKeysJson.value);
    }
    if (pageSegmentsJson.present) {
      map['page_segments_json'] = Variable<String>(pageSegmentsJson.value);
    }
    if (partsJson.present) {
      map['parts_json'] = Variable<String>(partsJson.value);
    }
    if (contentVersion.present) {
      map['content_version'] = Variable<int>(contentVersion.value);
    }
    if (externalId.present) {
      map['external_id'] = Variable<String>(externalId.value);
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<int>(completedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StudyLessonsCompanion(')
          ..write('environmentId: $environmentId, ')
          ..write('userId: $userId, ')
          ..write('id: $id, ')
          ..write('portableId: $portableId, ')
          ..write('chapterId: $chapterId, ')
          ..write('title: $title, ')
          ..write('position: $position, ')
          ..write('pageStart: $pageStart, ')
          ..write('pageEnd: $pageEnd, ')
          ..write('content: $content, ')
          ..write('topicKeysJson: $topicKeysJson, ')
          ..write('pageSegmentsJson: $pageSegmentsJson, ')
          ..write('partsJson: $partsJson, ')
          ..write('contentVersion: $contentVersion, ')
          ..write('externalId: $externalId, ')
          ..write('revision: $revision, ')
          ..write('completedAt: $completedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $StudyExercisesTable extends StudyExercises
    with TableInfo<$StudyExercisesTable, StudyExerciseRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StudyExercisesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _environmentIdMeta = const VerificationMeta(
    'environmentId',
  );
  @override
  late final GeneratedColumn<String> environmentId = GeneratedColumn<String>(
    'environment_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _portableIdMeta = const VerificationMeta(
    'portableId',
  );
  @override
  late final GeneratedColumn<String> portableId = GeneratedColumn<String>(
    'portable_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lessonIdMeta = const VerificationMeta(
    'lessonId',
  );
  @override
  late final GeneratedColumn<String> lessonId = GeneratedColumn<String>(
    'lesson_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _partIdMeta = const VerificationMeta('partId');
  @override
  late final GeneratedColumn<String> partId = GeneratedColumn<String>(
    'part_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _promptTextMeta = const VerificationMeta(
    'promptText',
  );
  @override
  late final GeneratedColumn<String> promptText = GeneratedColumn<String>(
    'text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stimulusTextMeta = const VerificationMeta(
    'stimulusText',
  );
  @override
  late final GeneratedColumn<String> stimulusText = GeneratedColumn<String>(
    'stimulus_text',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _optionsJsonMeta = const VerificationMeta(
    'optionsJson',
  );
  @override
  late final GeneratedColumn<String> optionsJson = GeneratedColumn<String>(
    'options_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _marksMeta = const VerificationMeta('marks');
  @override
  late final GeneratedColumn<double> marks = GeneratedColumn<double>(
    'marks',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _markingMethodMeta = const VerificationMeta(
    'markingMethod',
  );
  @override
  late final GeneratedColumn<String> markingMethod = GeneratedColumn<String>(
    'marking_method',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contentRevisionMeta = const VerificationMeta(
    'contentRevision',
  );
  @override
  late final GeneratedColumn<int> contentRevision = GeneratedColumn<int>(
    'content_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    environmentId,
    userId,
    id,
    portableId,
    lessonId,
    partId,
    position,
    type,
    promptText,
    stimulusText,
    optionsJson,
    marks,
    markingMethod,
    contentRevision,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'study_exercises';
  @override
  VerificationContext validateIntegrity(
    Insertable<StudyExerciseRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('environment_id')) {
      context.handle(
        _environmentIdMeta,
        environmentId.isAcceptableOrUnknown(
          data['environment_id']!,
          _environmentIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_environmentIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('portable_id')) {
      context.handle(
        _portableIdMeta,
        portableId.isAcceptableOrUnknown(data['portable_id']!, _portableIdMeta),
      );
    } else if (isInserting) {
      context.missing(_portableIdMeta);
    }
    if (data.containsKey('lesson_id')) {
      context.handle(
        _lessonIdMeta,
        lessonId.isAcceptableOrUnknown(data['lesson_id']!, _lessonIdMeta),
      );
    } else if (isInserting) {
      context.missing(_lessonIdMeta);
    }
    if (data.containsKey('part_id')) {
      context.handle(
        _partIdMeta,
        partId.isAcceptableOrUnknown(data['part_id']!, _partIdMeta),
      );
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('text')) {
      context.handle(
        _promptTextMeta,
        promptText.isAcceptableOrUnknown(data['text']!, _promptTextMeta),
      );
    } else if (isInserting) {
      context.missing(_promptTextMeta);
    }
    if (data.containsKey('stimulus_text')) {
      context.handle(
        _stimulusTextMeta,
        stimulusText.isAcceptableOrUnknown(
          data['stimulus_text']!,
          _stimulusTextMeta,
        ),
      );
    }
    if (data.containsKey('options_json')) {
      context.handle(
        _optionsJsonMeta,
        optionsJson.isAcceptableOrUnknown(
          data['options_json']!,
          _optionsJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_optionsJsonMeta);
    }
    if (data.containsKey('marks')) {
      context.handle(
        _marksMeta,
        marks.isAcceptableOrUnknown(data['marks']!, _marksMeta),
      );
    } else if (isInserting) {
      context.missing(_marksMeta);
    }
    if (data.containsKey('marking_method')) {
      context.handle(
        _markingMethodMeta,
        markingMethod.isAcceptableOrUnknown(
          data['marking_method']!,
          _markingMethodMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_markingMethodMeta);
    }
    if (data.containsKey('content_revision')) {
      context.handle(
        _contentRevisionMeta,
        contentRevision.isAcceptableOrUnknown(
          data['content_revision']!,
          _contentRevisionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_contentRevisionMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {environmentId, userId, id};
  @override
  StudyExerciseRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StudyExerciseRow(
      environmentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}environment_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      portableId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}portable_id'],
      )!,
      lessonId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lesson_id'],
      )!,
      partId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}part_id'],
      ),
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      promptText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}text'],
      )!,
      stimulusText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}stimulus_text'],
      ),
      optionsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}options_json'],
      )!,
      marks: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}marks'],
      )!,
      markingMethod: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}marking_method'],
      )!,
      contentRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}content_revision'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $StudyExercisesTable createAlias(String alias) {
    return $StudyExercisesTable(attachedDatabase, alias);
  }
}

class StudyExerciseRow extends DataClass
    implements Insertable<StudyExerciseRow> {
  final String environmentId;
  final String userId;
  final String id;
  final String portableId;
  final String lessonId;
  final String? partId;
  final int position;
  final String type;
  final String promptText;
  final String? stimulusText;
  final String optionsJson;
  final double marks;
  final String markingMethod;
  final int contentRevision;
  final int updatedAt;
  const StudyExerciseRow({
    required this.environmentId,
    required this.userId,
    required this.id,
    required this.portableId,
    required this.lessonId,
    this.partId,
    required this.position,
    required this.type,
    required this.promptText,
    this.stimulusText,
    required this.optionsJson,
    required this.marks,
    required this.markingMethod,
    required this.contentRevision,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['environment_id'] = Variable<String>(environmentId);
    map['user_id'] = Variable<String>(userId);
    map['id'] = Variable<String>(id);
    map['portable_id'] = Variable<String>(portableId);
    map['lesson_id'] = Variable<String>(lessonId);
    if (!nullToAbsent || partId != null) {
      map['part_id'] = Variable<String>(partId);
    }
    map['position'] = Variable<int>(position);
    map['type'] = Variable<String>(type);
    map['text'] = Variable<String>(promptText);
    if (!nullToAbsent || stimulusText != null) {
      map['stimulus_text'] = Variable<String>(stimulusText);
    }
    map['options_json'] = Variable<String>(optionsJson);
    map['marks'] = Variable<double>(marks);
    map['marking_method'] = Variable<String>(markingMethod);
    map['content_revision'] = Variable<int>(contentRevision);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  StudyExercisesCompanion toCompanion(bool nullToAbsent) {
    return StudyExercisesCompanion(
      environmentId: Value(environmentId),
      userId: Value(userId),
      id: Value(id),
      portableId: Value(portableId),
      lessonId: Value(lessonId),
      partId: partId == null && nullToAbsent
          ? const Value.absent()
          : Value(partId),
      position: Value(position),
      type: Value(type),
      promptText: Value(promptText),
      stimulusText: stimulusText == null && nullToAbsent
          ? const Value.absent()
          : Value(stimulusText),
      optionsJson: Value(optionsJson),
      marks: Value(marks),
      markingMethod: Value(markingMethod),
      contentRevision: Value(contentRevision),
      updatedAt: Value(updatedAt),
    );
  }

  factory StudyExerciseRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StudyExerciseRow(
      environmentId: serializer.fromJson<String>(json['environmentId']),
      userId: serializer.fromJson<String>(json['userId']),
      id: serializer.fromJson<String>(json['id']),
      portableId: serializer.fromJson<String>(json['portableId']),
      lessonId: serializer.fromJson<String>(json['lessonId']),
      partId: serializer.fromJson<String?>(json['partId']),
      position: serializer.fromJson<int>(json['position']),
      type: serializer.fromJson<String>(json['type']),
      promptText: serializer.fromJson<String>(json['promptText']),
      stimulusText: serializer.fromJson<String?>(json['stimulusText']),
      optionsJson: serializer.fromJson<String>(json['optionsJson']),
      marks: serializer.fromJson<double>(json['marks']),
      markingMethod: serializer.fromJson<String>(json['markingMethod']),
      contentRevision: serializer.fromJson<int>(json['contentRevision']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'environmentId': serializer.toJson<String>(environmentId),
      'userId': serializer.toJson<String>(userId),
      'id': serializer.toJson<String>(id),
      'portableId': serializer.toJson<String>(portableId),
      'lessonId': serializer.toJson<String>(lessonId),
      'partId': serializer.toJson<String?>(partId),
      'position': serializer.toJson<int>(position),
      'type': serializer.toJson<String>(type),
      'promptText': serializer.toJson<String>(promptText),
      'stimulusText': serializer.toJson<String?>(stimulusText),
      'optionsJson': serializer.toJson<String>(optionsJson),
      'marks': serializer.toJson<double>(marks),
      'markingMethod': serializer.toJson<String>(markingMethod),
      'contentRevision': serializer.toJson<int>(contentRevision),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  StudyExerciseRow copyWith({
    String? environmentId,
    String? userId,
    String? id,
    String? portableId,
    String? lessonId,
    Value<String?> partId = const Value.absent(),
    int? position,
    String? type,
    String? promptText,
    Value<String?> stimulusText = const Value.absent(),
    String? optionsJson,
    double? marks,
    String? markingMethod,
    int? contentRevision,
    int? updatedAt,
  }) => StudyExerciseRow(
    environmentId: environmentId ?? this.environmentId,
    userId: userId ?? this.userId,
    id: id ?? this.id,
    portableId: portableId ?? this.portableId,
    lessonId: lessonId ?? this.lessonId,
    partId: partId.present ? partId.value : this.partId,
    position: position ?? this.position,
    type: type ?? this.type,
    promptText: promptText ?? this.promptText,
    stimulusText: stimulusText.present ? stimulusText.value : this.stimulusText,
    optionsJson: optionsJson ?? this.optionsJson,
    marks: marks ?? this.marks,
    markingMethod: markingMethod ?? this.markingMethod,
    contentRevision: contentRevision ?? this.contentRevision,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  StudyExerciseRow copyWithCompanion(StudyExercisesCompanion data) {
    return StudyExerciseRow(
      environmentId: data.environmentId.present
          ? data.environmentId.value
          : this.environmentId,
      userId: data.userId.present ? data.userId.value : this.userId,
      id: data.id.present ? data.id.value : this.id,
      portableId: data.portableId.present
          ? data.portableId.value
          : this.portableId,
      lessonId: data.lessonId.present ? data.lessonId.value : this.lessonId,
      partId: data.partId.present ? data.partId.value : this.partId,
      position: data.position.present ? data.position.value : this.position,
      type: data.type.present ? data.type.value : this.type,
      promptText: data.promptText.present
          ? data.promptText.value
          : this.promptText,
      stimulusText: data.stimulusText.present
          ? data.stimulusText.value
          : this.stimulusText,
      optionsJson: data.optionsJson.present
          ? data.optionsJson.value
          : this.optionsJson,
      marks: data.marks.present ? data.marks.value : this.marks,
      markingMethod: data.markingMethod.present
          ? data.markingMethod.value
          : this.markingMethod,
      contentRevision: data.contentRevision.present
          ? data.contentRevision.value
          : this.contentRevision,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StudyExerciseRow(')
          ..write('environmentId: $environmentId, ')
          ..write('userId: $userId, ')
          ..write('id: $id, ')
          ..write('portableId: $portableId, ')
          ..write('lessonId: $lessonId, ')
          ..write('partId: $partId, ')
          ..write('position: $position, ')
          ..write('type: $type, ')
          ..write('promptText: $promptText, ')
          ..write('stimulusText: $stimulusText, ')
          ..write('optionsJson: $optionsJson, ')
          ..write('marks: $marks, ')
          ..write('markingMethod: $markingMethod, ')
          ..write('contentRevision: $contentRevision, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    environmentId,
    userId,
    id,
    portableId,
    lessonId,
    partId,
    position,
    type,
    promptText,
    stimulusText,
    optionsJson,
    marks,
    markingMethod,
    contentRevision,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StudyExerciseRow &&
          other.environmentId == this.environmentId &&
          other.userId == this.userId &&
          other.id == this.id &&
          other.portableId == this.portableId &&
          other.lessonId == this.lessonId &&
          other.partId == this.partId &&
          other.position == this.position &&
          other.type == this.type &&
          other.promptText == this.promptText &&
          other.stimulusText == this.stimulusText &&
          other.optionsJson == this.optionsJson &&
          other.marks == this.marks &&
          other.markingMethod == this.markingMethod &&
          other.contentRevision == this.contentRevision &&
          other.updatedAt == this.updatedAt);
}

class StudyExercisesCompanion extends UpdateCompanion<StudyExerciseRow> {
  final Value<String> environmentId;
  final Value<String> userId;
  final Value<String> id;
  final Value<String> portableId;
  final Value<String> lessonId;
  final Value<String?> partId;
  final Value<int> position;
  final Value<String> type;
  final Value<String> promptText;
  final Value<String?> stimulusText;
  final Value<String> optionsJson;
  final Value<double> marks;
  final Value<String> markingMethod;
  final Value<int> contentRevision;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const StudyExercisesCompanion({
    this.environmentId = const Value.absent(),
    this.userId = const Value.absent(),
    this.id = const Value.absent(),
    this.portableId = const Value.absent(),
    this.lessonId = const Value.absent(),
    this.partId = const Value.absent(),
    this.position = const Value.absent(),
    this.type = const Value.absent(),
    this.promptText = const Value.absent(),
    this.stimulusText = const Value.absent(),
    this.optionsJson = const Value.absent(),
    this.marks = const Value.absent(),
    this.markingMethod = const Value.absent(),
    this.contentRevision = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StudyExercisesCompanion.insert({
    required String environmentId,
    required String userId,
    required String id,
    required String portableId,
    required String lessonId,
    this.partId = const Value.absent(),
    required int position,
    required String type,
    required String promptText,
    this.stimulusText = const Value.absent(),
    required String optionsJson,
    required double marks,
    required String markingMethod,
    required int contentRevision,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : environmentId = Value(environmentId),
       userId = Value(userId),
       id = Value(id),
       portableId = Value(portableId),
       lessonId = Value(lessonId),
       position = Value(position),
       type = Value(type),
       promptText = Value(promptText),
       optionsJson = Value(optionsJson),
       marks = Value(marks),
       markingMethod = Value(markingMethod),
       contentRevision = Value(contentRevision),
       updatedAt = Value(updatedAt);
  static Insertable<StudyExerciseRow> custom({
    Expression<String>? environmentId,
    Expression<String>? userId,
    Expression<String>? id,
    Expression<String>? portableId,
    Expression<String>? lessonId,
    Expression<String>? partId,
    Expression<int>? position,
    Expression<String>? type,
    Expression<String>? promptText,
    Expression<String>? stimulusText,
    Expression<String>? optionsJson,
    Expression<double>? marks,
    Expression<String>? markingMethod,
    Expression<int>? contentRevision,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (environmentId != null) 'environment_id': environmentId,
      if (userId != null) 'user_id': userId,
      if (id != null) 'id': id,
      if (portableId != null) 'portable_id': portableId,
      if (lessonId != null) 'lesson_id': lessonId,
      if (partId != null) 'part_id': partId,
      if (position != null) 'position': position,
      if (type != null) 'type': type,
      if (promptText != null) 'text': promptText,
      if (stimulusText != null) 'stimulus_text': stimulusText,
      if (optionsJson != null) 'options_json': optionsJson,
      if (marks != null) 'marks': marks,
      if (markingMethod != null) 'marking_method': markingMethod,
      if (contentRevision != null) 'content_revision': contentRevision,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StudyExercisesCompanion copyWith({
    Value<String>? environmentId,
    Value<String>? userId,
    Value<String>? id,
    Value<String>? portableId,
    Value<String>? lessonId,
    Value<String?>? partId,
    Value<int>? position,
    Value<String>? type,
    Value<String>? promptText,
    Value<String?>? stimulusText,
    Value<String>? optionsJson,
    Value<double>? marks,
    Value<String>? markingMethod,
    Value<int>? contentRevision,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return StudyExercisesCompanion(
      environmentId: environmentId ?? this.environmentId,
      userId: userId ?? this.userId,
      id: id ?? this.id,
      portableId: portableId ?? this.portableId,
      lessonId: lessonId ?? this.lessonId,
      partId: partId ?? this.partId,
      position: position ?? this.position,
      type: type ?? this.type,
      promptText: promptText ?? this.promptText,
      stimulusText: stimulusText ?? this.stimulusText,
      optionsJson: optionsJson ?? this.optionsJson,
      marks: marks ?? this.marks,
      markingMethod: markingMethod ?? this.markingMethod,
      contentRevision: contentRevision ?? this.contentRevision,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (environmentId.present) {
      map['environment_id'] = Variable<String>(environmentId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (portableId.present) {
      map['portable_id'] = Variable<String>(portableId.value);
    }
    if (lessonId.present) {
      map['lesson_id'] = Variable<String>(lessonId.value);
    }
    if (partId.present) {
      map['part_id'] = Variable<String>(partId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (promptText.present) {
      map['text'] = Variable<String>(promptText.value);
    }
    if (stimulusText.present) {
      map['stimulus_text'] = Variable<String>(stimulusText.value);
    }
    if (optionsJson.present) {
      map['options_json'] = Variable<String>(optionsJson.value);
    }
    if (marks.present) {
      map['marks'] = Variable<double>(marks.value);
    }
    if (markingMethod.present) {
      map['marking_method'] = Variable<String>(markingMethod.value);
    }
    if (contentRevision.present) {
      map['content_revision'] = Variable<int>(contentRevision.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StudyExercisesCompanion(')
          ..write('environmentId: $environmentId, ')
          ..write('userId: $userId, ')
          ..write('id: $id, ')
          ..write('portableId: $portableId, ')
          ..write('lessonId: $lessonId, ')
          ..write('partId: $partId, ')
          ..write('position: $position, ')
          ..write('type: $type, ')
          ..write('promptText: $promptText, ')
          ..write('stimulusText: $stimulusText, ')
          ..write('optionsJson: $optionsJson, ')
          ..write('marks: $marks, ')
          ..write('markingMethod: $markingMethod, ')
          ..write('contentRevision: $contentRevision, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $StudyCardsTable extends StudyCards
    with TableInfo<$StudyCardsTable, StudyCardRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StudyCardsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _environmentIdMeta = const VerificationMeta(
    'environmentId',
  );
  @override
  late final GeneratedColumn<String> environmentId = GeneratedColumn<String>(
    'environment_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _portableIdMeta = const VerificationMeta(
    'portableId',
  );
  @override
  late final GeneratedColumn<String> portableId = GeneratedColumn<String>(
    'portable_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _subjectIdMeta = const VerificationMeta(
    'subjectId',
  );
  @override
  late final GeneratedColumn<String> subjectId = GeneratedColumn<String>(
    'subject_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lessonIdMeta = const VerificationMeta(
    'lessonId',
  );
  @override
  late final GeneratedColumn<String> lessonId = GeneratedColumn<String>(
    'lesson_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _frontMeta = const VerificationMeta('front');
  @override
  late final GeneratedColumn<String> front = GeneratedColumn<String>(
    'front',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _backMeta = const VerificationMeta('back');
  @override
  late final GeneratedColumn<String> back = GeneratedColumn<String>(
    'back',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hintMeta = const VerificationMeta('hint');
  @override
  late final GeneratedColumn<String> hint = GeneratedColumn<String>(
    'hint',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tagsJsonMeta = const VerificationMeta(
    'tagsJson',
  );
  @override
  late final GeneratedColumn<String> tagsJson = GeneratedColumn<String>(
    'tags_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceBatchIdMeta = const VerificationMeta(
    'sourceBatchId',
  );
  @override
  late final GeneratedColumn<String> sourceBatchId = GeneratedColumn<String>(
    'source_batch_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _frontBlocksJsonMeta = const VerificationMeta(
    'frontBlocksJson',
  );
  @override
  late final GeneratedColumn<String> frontBlocksJson = GeneratedColumn<String>(
    'front_blocks_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _hintBlocksJsonMeta = const VerificationMeta(
    'hintBlocksJson',
  );
  @override
  late final GeneratedColumn<String> hintBlocksJson = GeneratedColumn<String>(
    'hint_blocks_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _backBlocksJsonMeta = const VerificationMeta(
    'backBlocksJson',
  );
  @override
  late final GeneratedColumn<String> backBlocksJson = GeneratedColumn<String>(
    'back_blocks_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _sourceRefsJsonMeta = const VerificationMeta(
    'sourceRefsJson',
  );
  @override
  late final GeneratedColumn<String> sourceRefsJson = GeneratedColumn<String>(
    'source_refs_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _studyFormatMeta = const VerificationMeta(
    'studyFormat',
  );
  @override
  late final GeneratedColumn<String> studyFormat = GeneratedColumn<String>(
    'study_format',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('recall'),
  );
  static const VerificationMeta _knowledgeKindsJsonMeta =
      const VerificationMeta('knowledgeKindsJson');
  @override
  late final GeneratedColumn<String> knowledgeKindsJson =
      GeneratedColumn<String>(
        'knowledge_kinds_json',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('[]'),
      );
  static const VerificationMeta _assessmentActionMeta = const VerificationMeta(
    'assessmentAction',
  );
  @override
  late final GeneratedColumn<String> assessmentAction = GeneratedColumn<String>(
    'assessment_action',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _contentVersionMeta = const VerificationMeta(
    'contentVersion',
  );
  @override
  late final GeneratedColumn<int> contentVersion = GeneratedColumn<int>(
    'content_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _contentRevisionMeta = const VerificationMeta(
    'contentRevision',
  );
  @override
  late final GeneratedColumn<int> contentRevision = GeneratedColumn<int>(
    'content_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    environmentId,
    userId,
    id,
    portableId,
    subjectId,
    lessonId,
    front,
    back,
    hint,
    tagsJson,
    source,
    sourceBatchId,
    frontBlocksJson,
    hintBlocksJson,
    backBlocksJson,
    sourceRefsJson,
    studyFormat,
    knowledgeKindsJson,
    assessmentAction,
    contentVersion,
    contentRevision,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'study_cards';
  @override
  VerificationContext validateIntegrity(
    Insertable<StudyCardRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('environment_id')) {
      context.handle(
        _environmentIdMeta,
        environmentId.isAcceptableOrUnknown(
          data['environment_id']!,
          _environmentIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_environmentIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('portable_id')) {
      context.handle(
        _portableIdMeta,
        portableId.isAcceptableOrUnknown(data['portable_id']!, _portableIdMeta),
      );
    } else if (isInserting) {
      context.missing(_portableIdMeta);
    }
    if (data.containsKey('subject_id')) {
      context.handle(
        _subjectIdMeta,
        subjectId.isAcceptableOrUnknown(data['subject_id']!, _subjectIdMeta),
      );
    } else if (isInserting) {
      context.missing(_subjectIdMeta);
    }
    if (data.containsKey('lesson_id')) {
      context.handle(
        _lessonIdMeta,
        lessonId.isAcceptableOrUnknown(data['lesson_id']!, _lessonIdMeta),
      );
    }
    if (data.containsKey('front')) {
      context.handle(
        _frontMeta,
        front.isAcceptableOrUnknown(data['front']!, _frontMeta),
      );
    } else if (isInserting) {
      context.missing(_frontMeta);
    }
    if (data.containsKey('back')) {
      context.handle(
        _backMeta,
        back.isAcceptableOrUnknown(data['back']!, _backMeta),
      );
    } else if (isInserting) {
      context.missing(_backMeta);
    }
    if (data.containsKey('hint')) {
      context.handle(
        _hintMeta,
        hint.isAcceptableOrUnknown(data['hint']!, _hintMeta),
      );
    }
    if (data.containsKey('tags_json')) {
      context.handle(
        _tagsJsonMeta,
        tagsJson.isAcceptableOrUnknown(data['tags_json']!, _tagsJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_tagsJsonMeta);
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('source_batch_id')) {
      context.handle(
        _sourceBatchIdMeta,
        sourceBatchId.isAcceptableOrUnknown(
          data['source_batch_id']!,
          _sourceBatchIdMeta,
        ),
      );
    }
    if (data.containsKey('front_blocks_json')) {
      context.handle(
        _frontBlocksJsonMeta,
        frontBlocksJson.isAcceptableOrUnknown(
          data['front_blocks_json']!,
          _frontBlocksJsonMeta,
        ),
      );
    }
    if (data.containsKey('hint_blocks_json')) {
      context.handle(
        _hintBlocksJsonMeta,
        hintBlocksJson.isAcceptableOrUnknown(
          data['hint_blocks_json']!,
          _hintBlocksJsonMeta,
        ),
      );
    }
    if (data.containsKey('back_blocks_json')) {
      context.handle(
        _backBlocksJsonMeta,
        backBlocksJson.isAcceptableOrUnknown(
          data['back_blocks_json']!,
          _backBlocksJsonMeta,
        ),
      );
    }
    if (data.containsKey('source_refs_json')) {
      context.handle(
        _sourceRefsJsonMeta,
        sourceRefsJson.isAcceptableOrUnknown(
          data['source_refs_json']!,
          _sourceRefsJsonMeta,
        ),
      );
    }
    if (data.containsKey('study_format')) {
      context.handle(
        _studyFormatMeta,
        studyFormat.isAcceptableOrUnknown(
          data['study_format']!,
          _studyFormatMeta,
        ),
      );
    }
    if (data.containsKey('knowledge_kinds_json')) {
      context.handle(
        _knowledgeKindsJsonMeta,
        knowledgeKindsJson.isAcceptableOrUnknown(
          data['knowledge_kinds_json']!,
          _knowledgeKindsJsonMeta,
        ),
      );
    }
    if (data.containsKey('assessment_action')) {
      context.handle(
        _assessmentActionMeta,
        assessmentAction.isAcceptableOrUnknown(
          data['assessment_action']!,
          _assessmentActionMeta,
        ),
      );
    }
    if (data.containsKey('content_version')) {
      context.handle(
        _contentVersionMeta,
        contentVersion.isAcceptableOrUnknown(
          data['content_version']!,
          _contentVersionMeta,
        ),
      );
    }
    if (data.containsKey('content_revision')) {
      context.handle(
        _contentRevisionMeta,
        contentRevision.isAcceptableOrUnknown(
          data['content_revision']!,
          _contentRevisionMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {environmentId, userId, id};
  @override
  StudyCardRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StudyCardRow(
      environmentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}environment_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      portableId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}portable_id'],
      )!,
      subjectId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subject_id'],
      )!,
      lessonId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lesson_id'],
      ),
      front: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}front'],
      )!,
      back: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}back'],
      )!,
      hint: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hint'],
      ),
      tagsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tags_json'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      sourceBatchId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_batch_id'],
      ),
      frontBlocksJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}front_blocks_json'],
      )!,
      hintBlocksJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hint_blocks_json'],
      )!,
      backBlocksJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}back_blocks_json'],
      )!,
      sourceRefsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_refs_json'],
      )!,
      studyFormat: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}study_format'],
      )!,
      knowledgeKindsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}knowledge_kinds_json'],
      )!,
      assessmentAction: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}assessment_action'],
      ),
      contentVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}content_version'],
      )!,
      contentRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}content_revision'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $StudyCardsTable createAlias(String alias) {
    return $StudyCardsTable(attachedDatabase, alias);
  }
}

class StudyCardRow extends DataClass implements Insertable<StudyCardRow> {
  final String environmentId;
  final String userId;
  final String id;
  final String portableId;
  final String subjectId;
  final String? lessonId;
  final String front;
  final String back;
  final String? hint;
  final String tagsJson;
  final String source;
  final String? sourceBatchId;

  /// Rich card content from the shared contract. The legacy columns above stay
  /// authoritative when these are empty, so old cards keep working untouched.
  final String frontBlocksJson;
  final String hintBlocksJson;
  final String backBlocksJson;
  final String sourceRefsJson;
  final String studyFormat;
  final String knowledgeKindsJson;
  final String? assessmentAction;
  final int contentVersion;
  final int contentRevision;
  final int createdAt;
  final int updatedAt;
  const StudyCardRow({
    required this.environmentId,
    required this.userId,
    required this.id,
    required this.portableId,
    required this.subjectId,
    this.lessonId,
    required this.front,
    required this.back,
    this.hint,
    required this.tagsJson,
    required this.source,
    this.sourceBatchId,
    required this.frontBlocksJson,
    required this.hintBlocksJson,
    required this.backBlocksJson,
    required this.sourceRefsJson,
    required this.studyFormat,
    required this.knowledgeKindsJson,
    this.assessmentAction,
    required this.contentVersion,
    required this.contentRevision,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['environment_id'] = Variable<String>(environmentId);
    map['user_id'] = Variable<String>(userId);
    map['id'] = Variable<String>(id);
    map['portable_id'] = Variable<String>(portableId);
    map['subject_id'] = Variable<String>(subjectId);
    if (!nullToAbsent || lessonId != null) {
      map['lesson_id'] = Variable<String>(lessonId);
    }
    map['front'] = Variable<String>(front);
    map['back'] = Variable<String>(back);
    if (!nullToAbsent || hint != null) {
      map['hint'] = Variable<String>(hint);
    }
    map['tags_json'] = Variable<String>(tagsJson);
    map['source'] = Variable<String>(source);
    if (!nullToAbsent || sourceBatchId != null) {
      map['source_batch_id'] = Variable<String>(sourceBatchId);
    }
    map['front_blocks_json'] = Variable<String>(frontBlocksJson);
    map['hint_blocks_json'] = Variable<String>(hintBlocksJson);
    map['back_blocks_json'] = Variable<String>(backBlocksJson);
    map['source_refs_json'] = Variable<String>(sourceRefsJson);
    map['study_format'] = Variable<String>(studyFormat);
    map['knowledge_kinds_json'] = Variable<String>(knowledgeKindsJson);
    if (!nullToAbsent || assessmentAction != null) {
      map['assessment_action'] = Variable<String>(assessmentAction);
    }
    map['content_version'] = Variable<int>(contentVersion);
    map['content_revision'] = Variable<int>(contentRevision);
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  StudyCardsCompanion toCompanion(bool nullToAbsent) {
    return StudyCardsCompanion(
      environmentId: Value(environmentId),
      userId: Value(userId),
      id: Value(id),
      portableId: Value(portableId),
      subjectId: Value(subjectId),
      lessonId: lessonId == null && nullToAbsent
          ? const Value.absent()
          : Value(lessonId),
      front: Value(front),
      back: Value(back),
      hint: hint == null && nullToAbsent ? const Value.absent() : Value(hint),
      tagsJson: Value(tagsJson),
      source: Value(source),
      sourceBatchId: sourceBatchId == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceBatchId),
      frontBlocksJson: Value(frontBlocksJson),
      hintBlocksJson: Value(hintBlocksJson),
      backBlocksJson: Value(backBlocksJson),
      sourceRefsJson: Value(sourceRefsJson),
      studyFormat: Value(studyFormat),
      knowledgeKindsJson: Value(knowledgeKindsJson),
      assessmentAction: assessmentAction == null && nullToAbsent
          ? const Value.absent()
          : Value(assessmentAction),
      contentVersion: Value(contentVersion),
      contentRevision: Value(contentRevision),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory StudyCardRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StudyCardRow(
      environmentId: serializer.fromJson<String>(json['environmentId']),
      userId: serializer.fromJson<String>(json['userId']),
      id: serializer.fromJson<String>(json['id']),
      portableId: serializer.fromJson<String>(json['portableId']),
      subjectId: serializer.fromJson<String>(json['subjectId']),
      lessonId: serializer.fromJson<String?>(json['lessonId']),
      front: serializer.fromJson<String>(json['front']),
      back: serializer.fromJson<String>(json['back']),
      hint: serializer.fromJson<String?>(json['hint']),
      tagsJson: serializer.fromJson<String>(json['tagsJson']),
      source: serializer.fromJson<String>(json['source']),
      sourceBatchId: serializer.fromJson<String?>(json['sourceBatchId']),
      frontBlocksJson: serializer.fromJson<String>(json['frontBlocksJson']),
      hintBlocksJson: serializer.fromJson<String>(json['hintBlocksJson']),
      backBlocksJson: serializer.fromJson<String>(json['backBlocksJson']),
      sourceRefsJson: serializer.fromJson<String>(json['sourceRefsJson']),
      studyFormat: serializer.fromJson<String>(json['studyFormat']),
      knowledgeKindsJson: serializer.fromJson<String>(
        json['knowledgeKindsJson'],
      ),
      assessmentAction: serializer.fromJson<String?>(json['assessmentAction']),
      contentVersion: serializer.fromJson<int>(json['contentVersion']),
      contentRevision: serializer.fromJson<int>(json['contentRevision']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'environmentId': serializer.toJson<String>(environmentId),
      'userId': serializer.toJson<String>(userId),
      'id': serializer.toJson<String>(id),
      'portableId': serializer.toJson<String>(portableId),
      'subjectId': serializer.toJson<String>(subjectId),
      'lessonId': serializer.toJson<String?>(lessonId),
      'front': serializer.toJson<String>(front),
      'back': serializer.toJson<String>(back),
      'hint': serializer.toJson<String?>(hint),
      'tagsJson': serializer.toJson<String>(tagsJson),
      'source': serializer.toJson<String>(source),
      'sourceBatchId': serializer.toJson<String?>(sourceBatchId),
      'frontBlocksJson': serializer.toJson<String>(frontBlocksJson),
      'hintBlocksJson': serializer.toJson<String>(hintBlocksJson),
      'backBlocksJson': serializer.toJson<String>(backBlocksJson),
      'sourceRefsJson': serializer.toJson<String>(sourceRefsJson),
      'studyFormat': serializer.toJson<String>(studyFormat),
      'knowledgeKindsJson': serializer.toJson<String>(knowledgeKindsJson),
      'assessmentAction': serializer.toJson<String?>(assessmentAction),
      'contentVersion': serializer.toJson<int>(contentVersion),
      'contentRevision': serializer.toJson<int>(contentRevision),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  StudyCardRow copyWith({
    String? environmentId,
    String? userId,
    String? id,
    String? portableId,
    String? subjectId,
    Value<String?> lessonId = const Value.absent(),
    String? front,
    String? back,
    Value<String?> hint = const Value.absent(),
    String? tagsJson,
    String? source,
    Value<String?> sourceBatchId = const Value.absent(),
    String? frontBlocksJson,
    String? hintBlocksJson,
    String? backBlocksJson,
    String? sourceRefsJson,
    String? studyFormat,
    String? knowledgeKindsJson,
    Value<String?> assessmentAction = const Value.absent(),
    int? contentVersion,
    int? contentRevision,
    int? createdAt,
    int? updatedAt,
  }) => StudyCardRow(
    environmentId: environmentId ?? this.environmentId,
    userId: userId ?? this.userId,
    id: id ?? this.id,
    portableId: portableId ?? this.portableId,
    subjectId: subjectId ?? this.subjectId,
    lessonId: lessonId.present ? lessonId.value : this.lessonId,
    front: front ?? this.front,
    back: back ?? this.back,
    hint: hint.present ? hint.value : this.hint,
    tagsJson: tagsJson ?? this.tagsJson,
    source: source ?? this.source,
    sourceBatchId: sourceBatchId.present
        ? sourceBatchId.value
        : this.sourceBatchId,
    frontBlocksJson: frontBlocksJson ?? this.frontBlocksJson,
    hintBlocksJson: hintBlocksJson ?? this.hintBlocksJson,
    backBlocksJson: backBlocksJson ?? this.backBlocksJson,
    sourceRefsJson: sourceRefsJson ?? this.sourceRefsJson,
    studyFormat: studyFormat ?? this.studyFormat,
    knowledgeKindsJson: knowledgeKindsJson ?? this.knowledgeKindsJson,
    assessmentAction: assessmentAction.present
        ? assessmentAction.value
        : this.assessmentAction,
    contentVersion: contentVersion ?? this.contentVersion,
    contentRevision: contentRevision ?? this.contentRevision,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  StudyCardRow copyWithCompanion(StudyCardsCompanion data) {
    return StudyCardRow(
      environmentId: data.environmentId.present
          ? data.environmentId.value
          : this.environmentId,
      userId: data.userId.present ? data.userId.value : this.userId,
      id: data.id.present ? data.id.value : this.id,
      portableId: data.portableId.present
          ? data.portableId.value
          : this.portableId,
      subjectId: data.subjectId.present ? data.subjectId.value : this.subjectId,
      lessonId: data.lessonId.present ? data.lessonId.value : this.lessonId,
      front: data.front.present ? data.front.value : this.front,
      back: data.back.present ? data.back.value : this.back,
      hint: data.hint.present ? data.hint.value : this.hint,
      tagsJson: data.tagsJson.present ? data.tagsJson.value : this.tagsJson,
      source: data.source.present ? data.source.value : this.source,
      sourceBatchId: data.sourceBatchId.present
          ? data.sourceBatchId.value
          : this.sourceBatchId,
      frontBlocksJson: data.frontBlocksJson.present
          ? data.frontBlocksJson.value
          : this.frontBlocksJson,
      hintBlocksJson: data.hintBlocksJson.present
          ? data.hintBlocksJson.value
          : this.hintBlocksJson,
      backBlocksJson: data.backBlocksJson.present
          ? data.backBlocksJson.value
          : this.backBlocksJson,
      sourceRefsJson: data.sourceRefsJson.present
          ? data.sourceRefsJson.value
          : this.sourceRefsJson,
      studyFormat: data.studyFormat.present
          ? data.studyFormat.value
          : this.studyFormat,
      knowledgeKindsJson: data.knowledgeKindsJson.present
          ? data.knowledgeKindsJson.value
          : this.knowledgeKindsJson,
      assessmentAction: data.assessmentAction.present
          ? data.assessmentAction.value
          : this.assessmentAction,
      contentVersion: data.contentVersion.present
          ? data.contentVersion.value
          : this.contentVersion,
      contentRevision: data.contentRevision.present
          ? data.contentRevision.value
          : this.contentRevision,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StudyCardRow(')
          ..write('environmentId: $environmentId, ')
          ..write('userId: $userId, ')
          ..write('id: $id, ')
          ..write('portableId: $portableId, ')
          ..write('subjectId: $subjectId, ')
          ..write('lessonId: $lessonId, ')
          ..write('front: $front, ')
          ..write('back: $back, ')
          ..write('hint: $hint, ')
          ..write('tagsJson: $tagsJson, ')
          ..write('source: $source, ')
          ..write('sourceBatchId: $sourceBatchId, ')
          ..write('frontBlocksJson: $frontBlocksJson, ')
          ..write('hintBlocksJson: $hintBlocksJson, ')
          ..write('backBlocksJson: $backBlocksJson, ')
          ..write('sourceRefsJson: $sourceRefsJson, ')
          ..write('studyFormat: $studyFormat, ')
          ..write('knowledgeKindsJson: $knowledgeKindsJson, ')
          ..write('assessmentAction: $assessmentAction, ')
          ..write('contentVersion: $contentVersion, ')
          ..write('contentRevision: $contentRevision, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    environmentId,
    userId,
    id,
    portableId,
    subjectId,
    lessonId,
    front,
    back,
    hint,
    tagsJson,
    source,
    sourceBatchId,
    frontBlocksJson,
    hintBlocksJson,
    backBlocksJson,
    sourceRefsJson,
    studyFormat,
    knowledgeKindsJson,
    assessmentAction,
    contentVersion,
    contentRevision,
    createdAt,
    updatedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StudyCardRow &&
          other.environmentId == this.environmentId &&
          other.userId == this.userId &&
          other.id == this.id &&
          other.portableId == this.portableId &&
          other.subjectId == this.subjectId &&
          other.lessonId == this.lessonId &&
          other.front == this.front &&
          other.back == this.back &&
          other.hint == this.hint &&
          other.tagsJson == this.tagsJson &&
          other.source == this.source &&
          other.sourceBatchId == this.sourceBatchId &&
          other.frontBlocksJson == this.frontBlocksJson &&
          other.hintBlocksJson == this.hintBlocksJson &&
          other.backBlocksJson == this.backBlocksJson &&
          other.sourceRefsJson == this.sourceRefsJson &&
          other.studyFormat == this.studyFormat &&
          other.knowledgeKindsJson == this.knowledgeKindsJson &&
          other.assessmentAction == this.assessmentAction &&
          other.contentVersion == this.contentVersion &&
          other.contentRevision == this.contentRevision &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class StudyCardsCompanion extends UpdateCompanion<StudyCardRow> {
  final Value<String> environmentId;
  final Value<String> userId;
  final Value<String> id;
  final Value<String> portableId;
  final Value<String> subjectId;
  final Value<String?> lessonId;
  final Value<String> front;
  final Value<String> back;
  final Value<String?> hint;
  final Value<String> tagsJson;
  final Value<String> source;
  final Value<String?> sourceBatchId;
  final Value<String> frontBlocksJson;
  final Value<String> hintBlocksJson;
  final Value<String> backBlocksJson;
  final Value<String> sourceRefsJson;
  final Value<String> studyFormat;
  final Value<String> knowledgeKindsJson;
  final Value<String?> assessmentAction;
  final Value<int> contentVersion;
  final Value<int> contentRevision;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const StudyCardsCompanion({
    this.environmentId = const Value.absent(),
    this.userId = const Value.absent(),
    this.id = const Value.absent(),
    this.portableId = const Value.absent(),
    this.subjectId = const Value.absent(),
    this.lessonId = const Value.absent(),
    this.front = const Value.absent(),
    this.back = const Value.absent(),
    this.hint = const Value.absent(),
    this.tagsJson = const Value.absent(),
    this.source = const Value.absent(),
    this.sourceBatchId = const Value.absent(),
    this.frontBlocksJson = const Value.absent(),
    this.hintBlocksJson = const Value.absent(),
    this.backBlocksJson = const Value.absent(),
    this.sourceRefsJson = const Value.absent(),
    this.studyFormat = const Value.absent(),
    this.knowledgeKindsJson = const Value.absent(),
    this.assessmentAction = const Value.absent(),
    this.contentVersion = const Value.absent(),
    this.contentRevision = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StudyCardsCompanion.insert({
    required String environmentId,
    required String userId,
    required String id,
    required String portableId,
    required String subjectId,
    this.lessonId = const Value.absent(),
    required String front,
    required String back,
    this.hint = const Value.absent(),
    required String tagsJson,
    required String source,
    this.sourceBatchId = const Value.absent(),
    this.frontBlocksJson = const Value.absent(),
    this.hintBlocksJson = const Value.absent(),
    this.backBlocksJson = const Value.absent(),
    this.sourceRefsJson = const Value.absent(),
    this.studyFormat = const Value.absent(),
    this.knowledgeKindsJson = const Value.absent(),
    this.assessmentAction = const Value.absent(),
    this.contentVersion = const Value.absent(),
    this.contentRevision = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : environmentId = Value(environmentId),
       userId = Value(userId),
       id = Value(id),
       portableId = Value(portableId),
       subjectId = Value(subjectId),
       front = Value(front),
       back = Value(back),
       tagsJson = Value(tagsJson),
       source = Value(source),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<StudyCardRow> custom({
    Expression<String>? environmentId,
    Expression<String>? userId,
    Expression<String>? id,
    Expression<String>? portableId,
    Expression<String>? subjectId,
    Expression<String>? lessonId,
    Expression<String>? front,
    Expression<String>? back,
    Expression<String>? hint,
    Expression<String>? tagsJson,
    Expression<String>? source,
    Expression<String>? sourceBatchId,
    Expression<String>? frontBlocksJson,
    Expression<String>? hintBlocksJson,
    Expression<String>? backBlocksJson,
    Expression<String>? sourceRefsJson,
    Expression<String>? studyFormat,
    Expression<String>? knowledgeKindsJson,
    Expression<String>? assessmentAction,
    Expression<int>? contentVersion,
    Expression<int>? contentRevision,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (environmentId != null) 'environment_id': environmentId,
      if (userId != null) 'user_id': userId,
      if (id != null) 'id': id,
      if (portableId != null) 'portable_id': portableId,
      if (subjectId != null) 'subject_id': subjectId,
      if (lessonId != null) 'lesson_id': lessonId,
      if (front != null) 'front': front,
      if (back != null) 'back': back,
      if (hint != null) 'hint': hint,
      if (tagsJson != null) 'tags_json': tagsJson,
      if (source != null) 'source': source,
      if (sourceBatchId != null) 'source_batch_id': sourceBatchId,
      if (frontBlocksJson != null) 'front_blocks_json': frontBlocksJson,
      if (hintBlocksJson != null) 'hint_blocks_json': hintBlocksJson,
      if (backBlocksJson != null) 'back_blocks_json': backBlocksJson,
      if (sourceRefsJson != null) 'source_refs_json': sourceRefsJson,
      if (studyFormat != null) 'study_format': studyFormat,
      if (knowledgeKindsJson != null)
        'knowledge_kinds_json': knowledgeKindsJson,
      if (assessmentAction != null) 'assessment_action': assessmentAction,
      if (contentVersion != null) 'content_version': contentVersion,
      if (contentRevision != null) 'content_revision': contentRevision,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StudyCardsCompanion copyWith({
    Value<String>? environmentId,
    Value<String>? userId,
    Value<String>? id,
    Value<String>? portableId,
    Value<String>? subjectId,
    Value<String?>? lessonId,
    Value<String>? front,
    Value<String>? back,
    Value<String?>? hint,
    Value<String>? tagsJson,
    Value<String>? source,
    Value<String?>? sourceBatchId,
    Value<String>? frontBlocksJson,
    Value<String>? hintBlocksJson,
    Value<String>? backBlocksJson,
    Value<String>? sourceRefsJson,
    Value<String>? studyFormat,
    Value<String>? knowledgeKindsJson,
    Value<String?>? assessmentAction,
    Value<int>? contentVersion,
    Value<int>? contentRevision,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return StudyCardsCompanion(
      environmentId: environmentId ?? this.environmentId,
      userId: userId ?? this.userId,
      id: id ?? this.id,
      portableId: portableId ?? this.portableId,
      subjectId: subjectId ?? this.subjectId,
      lessonId: lessonId ?? this.lessonId,
      front: front ?? this.front,
      back: back ?? this.back,
      hint: hint ?? this.hint,
      tagsJson: tagsJson ?? this.tagsJson,
      source: source ?? this.source,
      sourceBatchId: sourceBatchId ?? this.sourceBatchId,
      frontBlocksJson: frontBlocksJson ?? this.frontBlocksJson,
      hintBlocksJson: hintBlocksJson ?? this.hintBlocksJson,
      backBlocksJson: backBlocksJson ?? this.backBlocksJson,
      sourceRefsJson: sourceRefsJson ?? this.sourceRefsJson,
      studyFormat: studyFormat ?? this.studyFormat,
      knowledgeKindsJson: knowledgeKindsJson ?? this.knowledgeKindsJson,
      assessmentAction: assessmentAction ?? this.assessmentAction,
      contentVersion: contentVersion ?? this.contentVersion,
      contentRevision: contentRevision ?? this.contentRevision,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (environmentId.present) {
      map['environment_id'] = Variable<String>(environmentId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (portableId.present) {
      map['portable_id'] = Variable<String>(portableId.value);
    }
    if (subjectId.present) {
      map['subject_id'] = Variable<String>(subjectId.value);
    }
    if (lessonId.present) {
      map['lesson_id'] = Variable<String>(lessonId.value);
    }
    if (front.present) {
      map['front'] = Variable<String>(front.value);
    }
    if (back.present) {
      map['back'] = Variable<String>(back.value);
    }
    if (hint.present) {
      map['hint'] = Variable<String>(hint.value);
    }
    if (tagsJson.present) {
      map['tags_json'] = Variable<String>(tagsJson.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (sourceBatchId.present) {
      map['source_batch_id'] = Variable<String>(sourceBatchId.value);
    }
    if (frontBlocksJson.present) {
      map['front_blocks_json'] = Variable<String>(frontBlocksJson.value);
    }
    if (hintBlocksJson.present) {
      map['hint_blocks_json'] = Variable<String>(hintBlocksJson.value);
    }
    if (backBlocksJson.present) {
      map['back_blocks_json'] = Variable<String>(backBlocksJson.value);
    }
    if (sourceRefsJson.present) {
      map['source_refs_json'] = Variable<String>(sourceRefsJson.value);
    }
    if (studyFormat.present) {
      map['study_format'] = Variable<String>(studyFormat.value);
    }
    if (knowledgeKindsJson.present) {
      map['knowledge_kinds_json'] = Variable<String>(knowledgeKindsJson.value);
    }
    if (assessmentAction.present) {
      map['assessment_action'] = Variable<String>(assessmentAction.value);
    }
    if (contentVersion.present) {
      map['content_version'] = Variable<int>(contentVersion.value);
    }
    if (contentRevision.present) {
      map['content_revision'] = Variable<int>(contentRevision.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StudyCardsCompanion(')
          ..write('environmentId: $environmentId, ')
          ..write('userId: $userId, ')
          ..write('id: $id, ')
          ..write('portableId: $portableId, ')
          ..write('subjectId: $subjectId, ')
          ..write('lessonId: $lessonId, ')
          ..write('front: $front, ')
          ..write('back: $back, ')
          ..write('hint: $hint, ')
          ..write('tagsJson: $tagsJson, ')
          ..write('source: $source, ')
          ..write('sourceBatchId: $sourceBatchId, ')
          ..write('frontBlocksJson: $frontBlocksJson, ')
          ..write('hintBlocksJson: $hintBlocksJson, ')
          ..write('backBlocksJson: $backBlocksJson, ')
          ..write('sourceRefsJson: $sourceRefsJson, ')
          ..write('studyFormat: $studyFormat, ')
          ..write('knowledgeKindsJson: $knowledgeKindsJson, ')
          ..write('assessmentAction: $assessmentAction, ')
          ..write('contentVersion: $contentVersion, ')
          ..write('contentRevision: $contentRevision, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SrsStatesTable extends SrsStates
    with TableInfo<$SrsStatesTable, SrsStateRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SrsStatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _environmentIdMeta = const VerificationMeta(
    'environmentId',
  );
  @override
  late final GeneratedColumn<String> environmentId = GeneratedColumn<String>(
    'environment_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cardIdMeta = const VerificationMeta('cardId');
  @override
  late final GeneratedColumn<String> cardId = GeneratedColumn<String>(
    'card_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _easeMeta = const VerificationMeta('ease');
  @override
  late final GeneratedColumn<double> ease = GeneratedColumn<double>(
    'ease',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _intervalDaysMeta = const VerificationMeta(
    'intervalDays',
  );
  @override
  late final GeneratedColumn<int> intervalDays = GeneratedColumn<int>(
    'interval_days',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _repsMeta = const VerificationMeta('reps');
  @override
  late final GeneratedColumn<int> reps = GeneratedColumn<int>(
    'reps',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lapsesMeta = const VerificationMeta('lapses');
  @override
  late final GeneratedColumn<int> lapses = GeneratedColumn<int>(
    'lapses',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _phaseMeta = const VerificationMeta('phase');
  @override
  late final GeneratedColumn<String> phase = GeneratedColumn<String>(
    'phase',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dueAtMeta = const VerificationMeta('dueAt');
  @override
  late final GeneratedColumn<int> dueAt = GeneratedColumn<int>(
    'due_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastReviewedAtMeta = const VerificationMeta(
    'lastReviewedAt',
  );
  @override
  late final GeneratedColumn<int> lastReviewedAt = GeneratedColumn<int>(
    'last_reviewed_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    environmentId,
    userId,
    cardId,
    ease,
    intervalDays,
    reps,
    lapses,
    phase,
    dueAt,
    lastReviewedAt,
    revision,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'srs_states';
  @override
  VerificationContext validateIntegrity(
    Insertable<SrsStateRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('environment_id')) {
      context.handle(
        _environmentIdMeta,
        environmentId.isAcceptableOrUnknown(
          data['environment_id']!,
          _environmentIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_environmentIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('card_id')) {
      context.handle(
        _cardIdMeta,
        cardId.isAcceptableOrUnknown(data['card_id']!, _cardIdMeta),
      );
    } else if (isInserting) {
      context.missing(_cardIdMeta);
    }
    if (data.containsKey('ease')) {
      context.handle(
        _easeMeta,
        ease.isAcceptableOrUnknown(data['ease']!, _easeMeta),
      );
    } else if (isInserting) {
      context.missing(_easeMeta);
    }
    if (data.containsKey('interval_days')) {
      context.handle(
        _intervalDaysMeta,
        intervalDays.isAcceptableOrUnknown(
          data['interval_days']!,
          _intervalDaysMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_intervalDaysMeta);
    }
    if (data.containsKey('reps')) {
      context.handle(
        _repsMeta,
        reps.isAcceptableOrUnknown(data['reps']!, _repsMeta),
      );
    } else if (isInserting) {
      context.missing(_repsMeta);
    }
    if (data.containsKey('lapses')) {
      context.handle(
        _lapsesMeta,
        lapses.isAcceptableOrUnknown(data['lapses']!, _lapsesMeta),
      );
    } else if (isInserting) {
      context.missing(_lapsesMeta);
    }
    if (data.containsKey('phase')) {
      context.handle(
        _phaseMeta,
        phase.isAcceptableOrUnknown(data['phase']!, _phaseMeta),
      );
    } else if (isInserting) {
      context.missing(_phaseMeta);
    }
    if (data.containsKey('due_at')) {
      context.handle(
        _dueAtMeta,
        dueAt.isAcceptableOrUnknown(data['due_at']!, _dueAtMeta),
      );
    } else if (isInserting) {
      context.missing(_dueAtMeta);
    }
    if (data.containsKey('last_reviewed_at')) {
      context.handle(
        _lastReviewedAtMeta,
        lastReviewedAt.isAcceptableOrUnknown(
          data['last_reviewed_at']!,
          _lastReviewedAtMeta,
        ),
      );
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    } else if (isInserting) {
      context.missing(_revisionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {environmentId, userId, cardId};
  @override
  SrsStateRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SrsStateRow(
      environmentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}environment_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      cardId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}card_id'],
      )!,
      ease: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}ease'],
      )!,
      intervalDays: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}interval_days'],
      )!,
      reps: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}reps'],
      )!,
      lapses: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}lapses'],
      )!,
      phase: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}phase'],
      )!,
      dueAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}due_at'],
      )!,
      lastReviewedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_reviewed_at'],
      ),
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
    );
  }

  @override
  $SrsStatesTable createAlias(String alias) {
    return $SrsStatesTable(attachedDatabase, alias);
  }
}

class SrsStateRow extends DataClass implements Insertable<SrsStateRow> {
  final String environmentId;
  final String userId;
  final String cardId;
  final double ease;
  final int intervalDays;
  final int reps;
  final int lapses;
  final String phase;
  final int dueAt;
  final int? lastReviewedAt;

  /// Bumped on every applied rating so a retried or duplicated request can be
  /// recognised instead of rating the same card twice.
  final int revision;
  const SrsStateRow({
    required this.environmentId,
    required this.userId,
    required this.cardId,
    required this.ease,
    required this.intervalDays,
    required this.reps,
    required this.lapses,
    required this.phase,
    required this.dueAt,
    this.lastReviewedAt,
    required this.revision,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['environment_id'] = Variable<String>(environmentId);
    map['user_id'] = Variable<String>(userId);
    map['card_id'] = Variable<String>(cardId);
    map['ease'] = Variable<double>(ease);
    map['interval_days'] = Variable<int>(intervalDays);
    map['reps'] = Variable<int>(reps);
    map['lapses'] = Variable<int>(lapses);
    map['phase'] = Variable<String>(phase);
    map['due_at'] = Variable<int>(dueAt);
    if (!nullToAbsent || lastReviewedAt != null) {
      map['last_reviewed_at'] = Variable<int>(lastReviewedAt);
    }
    map['revision'] = Variable<int>(revision);
    return map;
  }

  SrsStatesCompanion toCompanion(bool nullToAbsent) {
    return SrsStatesCompanion(
      environmentId: Value(environmentId),
      userId: Value(userId),
      cardId: Value(cardId),
      ease: Value(ease),
      intervalDays: Value(intervalDays),
      reps: Value(reps),
      lapses: Value(lapses),
      phase: Value(phase),
      dueAt: Value(dueAt),
      lastReviewedAt: lastReviewedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastReviewedAt),
      revision: Value(revision),
    );
  }

  factory SrsStateRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SrsStateRow(
      environmentId: serializer.fromJson<String>(json['environmentId']),
      userId: serializer.fromJson<String>(json['userId']),
      cardId: serializer.fromJson<String>(json['cardId']),
      ease: serializer.fromJson<double>(json['ease']),
      intervalDays: serializer.fromJson<int>(json['intervalDays']),
      reps: serializer.fromJson<int>(json['reps']),
      lapses: serializer.fromJson<int>(json['lapses']),
      phase: serializer.fromJson<String>(json['phase']),
      dueAt: serializer.fromJson<int>(json['dueAt']),
      lastReviewedAt: serializer.fromJson<int?>(json['lastReviewedAt']),
      revision: serializer.fromJson<int>(json['revision']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'environmentId': serializer.toJson<String>(environmentId),
      'userId': serializer.toJson<String>(userId),
      'cardId': serializer.toJson<String>(cardId),
      'ease': serializer.toJson<double>(ease),
      'intervalDays': serializer.toJson<int>(intervalDays),
      'reps': serializer.toJson<int>(reps),
      'lapses': serializer.toJson<int>(lapses),
      'phase': serializer.toJson<String>(phase),
      'dueAt': serializer.toJson<int>(dueAt),
      'lastReviewedAt': serializer.toJson<int?>(lastReviewedAt),
      'revision': serializer.toJson<int>(revision),
    };
  }

  SrsStateRow copyWith({
    String? environmentId,
    String? userId,
    String? cardId,
    double? ease,
    int? intervalDays,
    int? reps,
    int? lapses,
    String? phase,
    int? dueAt,
    Value<int?> lastReviewedAt = const Value.absent(),
    int? revision,
  }) => SrsStateRow(
    environmentId: environmentId ?? this.environmentId,
    userId: userId ?? this.userId,
    cardId: cardId ?? this.cardId,
    ease: ease ?? this.ease,
    intervalDays: intervalDays ?? this.intervalDays,
    reps: reps ?? this.reps,
    lapses: lapses ?? this.lapses,
    phase: phase ?? this.phase,
    dueAt: dueAt ?? this.dueAt,
    lastReviewedAt: lastReviewedAt.present
        ? lastReviewedAt.value
        : this.lastReviewedAt,
    revision: revision ?? this.revision,
  );
  SrsStateRow copyWithCompanion(SrsStatesCompanion data) {
    return SrsStateRow(
      environmentId: data.environmentId.present
          ? data.environmentId.value
          : this.environmentId,
      userId: data.userId.present ? data.userId.value : this.userId,
      cardId: data.cardId.present ? data.cardId.value : this.cardId,
      ease: data.ease.present ? data.ease.value : this.ease,
      intervalDays: data.intervalDays.present
          ? data.intervalDays.value
          : this.intervalDays,
      reps: data.reps.present ? data.reps.value : this.reps,
      lapses: data.lapses.present ? data.lapses.value : this.lapses,
      phase: data.phase.present ? data.phase.value : this.phase,
      dueAt: data.dueAt.present ? data.dueAt.value : this.dueAt,
      lastReviewedAt: data.lastReviewedAt.present
          ? data.lastReviewedAt.value
          : this.lastReviewedAt,
      revision: data.revision.present ? data.revision.value : this.revision,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SrsStateRow(')
          ..write('environmentId: $environmentId, ')
          ..write('userId: $userId, ')
          ..write('cardId: $cardId, ')
          ..write('ease: $ease, ')
          ..write('intervalDays: $intervalDays, ')
          ..write('reps: $reps, ')
          ..write('lapses: $lapses, ')
          ..write('phase: $phase, ')
          ..write('dueAt: $dueAt, ')
          ..write('lastReviewedAt: $lastReviewedAt, ')
          ..write('revision: $revision')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    environmentId,
    userId,
    cardId,
    ease,
    intervalDays,
    reps,
    lapses,
    phase,
    dueAt,
    lastReviewedAt,
    revision,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SrsStateRow &&
          other.environmentId == this.environmentId &&
          other.userId == this.userId &&
          other.cardId == this.cardId &&
          other.ease == this.ease &&
          other.intervalDays == this.intervalDays &&
          other.reps == this.reps &&
          other.lapses == this.lapses &&
          other.phase == this.phase &&
          other.dueAt == this.dueAt &&
          other.lastReviewedAt == this.lastReviewedAt &&
          other.revision == this.revision);
}

class SrsStatesCompanion extends UpdateCompanion<SrsStateRow> {
  final Value<String> environmentId;
  final Value<String> userId;
  final Value<String> cardId;
  final Value<double> ease;
  final Value<int> intervalDays;
  final Value<int> reps;
  final Value<int> lapses;
  final Value<String> phase;
  final Value<int> dueAt;
  final Value<int?> lastReviewedAt;
  final Value<int> revision;
  final Value<int> rowid;
  const SrsStatesCompanion({
    this.environmentId = const Value.absent(),
    this.userId = const Value.absent(),
    this.cardId = const Value.absent(),
    this.ease = const Value.absent(),
    this.intervalDays = const Value.absent(),
    this.reps = const Value.absent(),
    this.lapses = const Value.absent(),
    this.phase = const Value.absent(),
    this.dueAt = const Value.absent(),
    this.lastReviewedAt = const Value.absent(),
    this.revision = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SrsStatesCompanion.insert({
    required String environmentId,
    required String userId,
    required String cardId,
    required double ease,
    required int intervalDays,
    required int reps,
    required int lapses,
    required String phase,
    required int dueAt,
    this.lastReviewedAt = const Value.absent(),
    required int revision,
    this.rowid = const Value.absent(),
  }) : environmentId = Value(environmentId),
       userId = Value(userId),
       cardId = Value(cardId),
       ease = Value(ease),
       intervalDays = Value(intervalDays),
       reps = Value(reps),
       lapses = Value(lapses),
       phase = Value(phase),
       dueAt = Value(dueAt),
       revision = Value(revision);
  static Insertable<SrsStateRow> custom({
    Expression<String>? environmentId,
    Expression<String>? userId,
    Expression<String>? cardId,
    Expression<double>? ease,
    Expression<int>? intervalDays,
    Expression<int>? reps,
    Expression<int>? lapses,
    Expression<String>? phase,
    Expression<int>? dueAt,
    Expression<int>? lastReviewedAt,
    Expression<int>? revision,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (environmentId != null) 'environment_id': environmentId,
      if (userId != null) 'user_id': userId,
      if (cardId != null) 'card_id': cardId,
      if (ease != null) 'ease': ease,
      if (intervalDays != null) 'interval_days': intervalDays,
      if (reps != null) 'reps': reps,
      if (lapses != null) 'lapses': lapses,
      if (phase != null) 'phase': phase,
      if (dueAt != null) 'due_at': dueAt,
      if (lastReviewedAt != null) 'last_reviewed_at': lastReviewedAt,
      if (revision != null) 'revision': revision,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SrsStatesCompanion copyWith({
    Value<String>? environmentId,
    Value<String>? userId,
    Value<String>? cardId,
    Value<double>? ease,
    Value<int>? intervalDays,
    Value<int>? reps,
    Value<int>? lapses,
    Value<String>? phase,
    Value<int>? dueAt,
    Value<int?>? lastReviewedAt,
    Value<int>? revision,
    Value<int>? rowid,
  }) {
    return SrsStatesCompanion(
      environmentId: environmentId ?? this.environmentId,
      userId: userId ?? this.userId,
      cardId: cardId ?? this.cardId,
      ease: ease ?? this.ease,
      intervalDays: intervalDays ?? this.intervalDays,
      reps: reps ?? this.reps,
      lapses: lapses ?? this.lapses,
      phase: phase ?? this.phase,
      dueAt: dueAt ?? this.dueAt,
      lastReviewedAt: lastReviewedAt ?? this.lastReviewedAt,
      revision: revision ?? this.revision,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (environmentId.present) {
      map['environment_id'] = Variable<String>(environmentId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (cardId.present) {
      map['card_id'] = Variable<String>(cardId.value);
    }
    if (ease.present) {
      map['ease'] = Variable<double>(ease.value);
    }
    if (intervalDays.present) {
      map['interval_days'] = Variable<int>(intervalDays.value);
    }
    if (reps.present) {
      map['reps'] = Variable<int>(reps.value);
    }
    if (lapses.present) {
      map['lapses'] = Variable<int>(lapses.value);
    }
    if (phase.present) {
      map['phase'] = Variable<String>(phase.value);
    }
    if (dueAt.present) {
      map['due_at'] = Variable<int>(dueAt.value);
    }
    if (lastReviewedAt.present) {
      map['last_reviewed_at'] = Variable<int>(lastReviewedAt.value);
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SrsStatesCompanion(')
          ..write('environmentId: $environmentId, ')
          ..write('userId: $userId, ')
          ..write('cardId: $cardId, ')
          ..write('ease: $ease, ')
          ..write('intervalDays: $intervalDays, ')
          ..write('reps: $reps, ')
          ..write('lapses: $lapses, ')
          ..write('phase: $phase, ')
          ..write('dueAt: $dueAt, ')
          ..write('lastReviewedAt: $lastReviewedAt, ')
          ..write('revision: $revision, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $StudySessionsTable extends StudySessions
    with TableInfo<$StudySessionsTable, StudySessionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StudySessionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _environmentIdMeta = const VerificationMeta(
    'environmentId',
  );
  @override
  late final GeneratedColumn<String> environmentId = GeneratedColumn<String>(
    'environment_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _subjectIdMeta = const VerificationMeta(
    'subjectId',
  );
  @override
  late final GeneratedColumn<String> subjectId = GeneratedColumn<String>(
    'subject_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lessonIdMeta = const VerificationMeta(
    'lessonId',
  );
  @override
  late final GeneratedColumn<String> lessonId = GeneratedColumn<String>(
    'lesson_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _practiceOnlyMeta = const VerificationMeta(
    'practiceOnly',
  );
  @override
  late final GeneratedColumn<bool> practiceOnly = GeneratedColumn<bool>(
    'practice_only',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("practice_only" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _queueJsonMeta = const VerificationMeta(
    'queueJson',
  );
  @override
  late final GeneratedColumn<String> queueJson = GeneratedColumn<String>(
    'queue_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cursorMeta = const VerificationMeta('cursor');
  @override
  late final GeneratedColumn<int> cursor = GeneratedColumn<int>(
    'cursor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _reviewedCountMeta = const VerificationMeta(
    'reviewedCount',
  );
  @override
  late final GeneratedColumn<int> reviewedCount = GeneratedColumn<int>(
    'reviewed_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _againCountMeta = const VerificationMeta(
    'againCount',
  );
  @override
  late final GeneratedColumn<int> againCount = GeneratedColumn<int>(
    'again_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _phaseMeta = const VerificationMeta('phase');
  @override
  late final GeneratedColumn<String> phase = GeneratedColumn<String>(
    'phase',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    environmentId,
    userId,
    id,
    subjectId,
    lessonId,
    practiceOnly,
    queueJson,
    cursor,
    reviewedCount,
    againCount,
    phase,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'study_sessions';
  @override
  VerificationContext validateIntegrity(
    Insertable<StudySessionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('environment_id')) {
      context.handle(
        _environmentIdMeta,
        environmentId.isAcceptableOrUnknown(
          data['environment_id']!,
          _environmentIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_environmentIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('subject_id')) {
      context.handle(
        _subjectIdMeta,
        subjectId.isAcceptableOrUnknown(data['subject_id']!, _subjectIdMeta),
      );
    }
    if (data.containsKey('lesson_id')) {
      context.handle(
        _lessonIdMeta,
        lessonId.isAcceptableOrUnknown(data['lesson_id']!, _lessonIdMeta),
      );
    }
    if (data.containsKey('practice_only')) {
      context.handle(
        _practiceOnlyMeta,
        practiceOnly.isAcceptableOrUnknown(
          data['practice_only']!,
          _practiceOnlyMeta,
        ),
      );
    }
    if (data.containsKey('queue_json')) {
      context.handle(
        _queueJsonMeta,
        queueJson.isAcceptableOrUnknown(data['queue_json']!, _queueJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_queueJsonMeta);
    }
    if (data.containsKey('cursor')) {
      context.handle(
        _cursorMeta,
        cursor.isAcceptableOrUnknown(data['cursor']!, _cursorMeta),
      );
    } else if (isInserting) {
      context.missing(_cursorMeta);
    }
    if (data.containsKey('reviewed_count')) {
      context.handle(
        _reviewedCountMeta,
        reviewedCount.isAcceptableOrUnknown(
          data['reviewed_count']!,
          _reviewedCountMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_reviewedCountMeta);
    }
    if (data.containsKey('again_count')) {
      context.handle(
        _againCountMeta,
        againCount.isAcceptableOrUnknown(data['again_count']!, _againCountMeta),
      );
    } else if (isInserting) {
      context.missing(_againCountMeta);
    }
    if (data.containsKey('phase')) {
      context.handle(
        _phaseMeta,
        phase.isAcceptableOrUnknown(data['phase']!, _phaseMeta),
      );
    } else if (isInserting) {
      context.missing(_phaseMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {environmentId, userId, id};
  @override
  StudySessionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StudySessionRow(
      environmentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}environment_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      subjectId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subject_id'],
      ),
      lessonId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lesson_id'],
      ),
      practiceOnly: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}practice_only'],
      )!,
      queueJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}queue_json'],
      )!,
      cursor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cursor'],
      )!,
      reviewedCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}reviewed_count'],
      )!,
      againCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}again_count'],
      )!,
      phase: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}phase'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $StudySessionsTable createAlias(String alias) {
    return $StudySessionsTable(attachedDatabase, alias);
  }
}

class StudySessionRow extends DataClass implements Insertable<StudySessionRow> {
  final String environmentId;
  final String userId;
  final String id;
  final String? subjectId;

  /// Set when the run practises one lesson's cards; null for the subject and
  /// all-subject runs. No foreign key: SQLite cannot add one to an existing
  /// table, and a deleted lesson only ends the run, it does not corrupt it.
  final String? lessonId;

  /// The repeat-the-missed pass: ratings are recorded for the summary but do
  /// not touch the review schedule.
  final bool practiceOnly;

  /// The queue is frozen when the session starts so a card added mid-session
  /// cannot be rated twice or skipped by accident.
  final String queueJson;
  final int cursor;
  final int reviewedCount;
  final int againCount;
  final String phase;
  final int createdAt;
  final int updatedAt;
  const StudySessionRow({
    required this.environmentId,
    required this.userId,
    required this.id,
    this.subjectId,
    this.lessonId,
    required this.practiceOnly,
    required this.queueJson,
    required this.cursor,
    required this.reviewedCount,
    required this.againCount,
    required this.phase,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['environment_id'] = Variable<String>(environmentId);
    map['user_id'] = Variable<String>(userId);
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || subjectId != null) {
      map['subject_id'] = Variable<String>(subjectId);
    }
    if (!nullToAbsent || lessonId != null) {
      map['lesson_id'] = Variable<String>(lessonId);
    }
    map['practice_only'] = Variable<bool>(practiceOnly);
    map['queue_json'] = Variable<String>(queueJson);
    map['cursor'] = Variable<int>(cursor);
    map['reviewed_count'] = Variable<int>(reviewedCount);
    map['again_count'] = Variable<int>(againCount);
    map['phase'] = Variable<String>(phase);
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  StudySessionsCompanion toCompanion(bool nullToAbsent) {
    return StudySessionsCompanion(
      environmentId: Value(environmentId),
      userId: Value(userId),
      id: Value(id),
      subjectId: subjectId == null && nullToAbsent
          ? const Value.absent()
          : Value(subjectId),
      lessonId: lessonId == null && nullToAbsent
          ? const Value.absent()
          : Value(lessonId),
      practiceOnly: Value(practiceOnly),
      queueJson: Value(queueJson),
      cursor: Value(cursor),
      reviewedCount: Value(reviewedCount),
      againCount: Value(againCount),
      phase: Value(phase),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory StudySessionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StudySessionRow(
      environmentId: serializer.fromJson<String>(json['environmentId']),
      userId: serializer.fromJson<String>(json['userId']),
      id: serializer.fromJson<String>(json['id']),
      subjectId: serializer.fromJson<String?>(json['subjectId']),
      lessonId: serializer.fromJson<String?>(json['lessonId']),
      practiceOnly: serializer.fromJson<bool>(json['practiceOnly']),
      queueJson: serializer.fromJson<String>(json['queueJson']),
      cursor: serializer.fromJson<int>(json['cursor']),
      reviewedCount: serializer.fromJson<int>(json['reviewedCount']),
      againCount: serializer.fromJson<int>(json['againCount']),
      phase: serializer.fromJson<String>(json['phase']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'environmentId': serializer.toJson<String>(environmentId),
      'userId': serializer.toJson<String>(userId),
      'id': serializer.toJson<String>(id),
      'subjectId': serializer.toJson<String?>(subjectId),
      'lessonId': serializer.toJson<String?>(lessonId),
      'practiceOnly': serializer.toJson<bool>(practiceOnly),
      'queueJson': serializer.toJson<String>(queueJson),
      'cursor': serializer.toJson<int>(cursor),
      'reviewedCount': serializer.toJson<int>(reviewedCount),
      'againCount': serializer.toJson<int>(againCount),
      'phase': serializer.toJson<String>(phase),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  StudySessionRow copyWith({
    String? environmentId,
    String? userId,
    String? id,
    Value<String?> subjectId = const Value.absent(),
    Value<String?> lessonId = const Value.absent(),
    bool? practiceOnly,
    String? queueJson,
    int? cursor,
    int? reviewedCount,
    int? againCount,
    String? phase,
    int? createdAt,
    int? updatedAt,
  }) => StudySessionRow(
    environmentId: environmentId ?? this.environmentId,
    userId: userId ?? this.userId,
    id: id ?? this.id,
    subjectId: subjectId.present ? subjectId.value : this.subjectId,
    lessonId: lessonId.present ? lessonId.value : this.lessonId,
    practiceOnly: practiceOnly ?? this.practiceOnly,
    queueJson: queueJson ?? this.queueJson,
    cursor: cursor ?? this.cursor,
    reviewedCount: reviewedCount ?? this.reviewedCount,
    againCount: againCount ?? this.againCount,
    phase: phase ?? this.phase,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  StudySessionRow copyWithCompanion(StudySessionsCompanion data) {
    return StudySessionRow(
      environmentId: data.environmentId.present
          ? data.environmentId.value
          : this.environmentId,
      userId: data.userId.present ? data.userId.value : this.userId,
      id: data.id.present ? data.id.value : this.id,
      subjectId: data.subjectId.present ? data.subjectId.value : this.subjectId,
      lessonId: data.lessonId.present ? data.lessonId.value : this.lessonId,
      practiceOnly: data.practiceOnly.present
          ? data.practiceOnly.value
          : this.practiceOnly,
      queueJson: data.queueJson.present ? data.queueJson.value : this.queueJson,
      cursor: data.cursor.present ? data.cursor.value : this.cursor,
      reviewedCount: data.reviewedCount.present
          ? data.reviewedCount.value
          : this.reviewedCount,
      againCount: data.againCount.present
          ? data.againCount.value
          : this.againCount,
      phase: data.phase.present ? data.phase.value : this.phase,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StudySessionRow(')
          ..write('environmentId: $environmentId, ')
          ..write('userId: $userId, ')
          ..write('id: $id, ')
          ..write('subjectId: $subjectId, ')
          ..write('lessonId: $lessonId, ')
          ..write('practiceOnly: $practiceOnly, ')
          ..write('queueJson: $queueJson, ')
          ..write('cursor: $cursor, ')
          ..write('reviewedCount: $reviewedCount, ')
          ..write('againCount: $againCount, ')
          ..write('phase: $phase, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    environmentId,
    userId,
    id,
    subjectId,
    lessonId,
    practiceOnly,
    queueJson,
    cursor,
    reviewedCount,
    againCount,
    phase,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StudySessionRow &&
          other.environmentId == this.environmentId &&
          other.userId == this.userId &&
          other.id == this.id &&
          other.subjectId == this.subjectId &&
          other.lessonId == this.lessonId &&
          other.practiceOnly == this.practiceOnly &&
          other.queueJson == this.queueJson &&
          other.cursor == this.cursor &&
          other.reviewedCount == this.reviewedCount &&
          other.againCount == this.againCount &&
          other.phase == this.phase &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class StudySessionsCompanion extends UpdateCompanion<StudySessionRow> {
  final Value<String> environmentId;
  final Value<String> userId;
  final Value<String> id;
  final Value<String?> subjectId;
  final Value<String?> lessonId;
  final Value<bool> practiceOnly;
  final Value<String> queueJson;
  final Value<int> cursor;
  final Value<int> reviewedCount;
  final Value<int> againCount;
  final Value<String> phase;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const StudySessionsCompanion({
    this.environmentId = const Value.absent(),
    this.userId = const Value.absent(),
    this.id = const Value.absent(),
    this.subjectId = const Value.absent(),
    this.lessonId = const Value.absent(),
    this.practiceOnly = const Value.absent(),
    this.queueJson = const Value.absent(),
    this.cursor = const Value.absent(),
    this.reviewedCount = const Value.absent(),
    this.againCount = const Value.absent(),
    this.phase = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StudySessionsCompanion.insert({
    required String environmentId,
    required String userId,
    required String id,
    this.subjectId = const Value.absent(),
    this.lessonId = const Value.absent(),
    this.practiceOnly = const Value.absent(),
    required String queueJson,
    required int cursor,
    required int reviewedCount,
    required int againCount,
    required String phase,
    required int createdAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : environmentId = Value(environmentId),
       userId = Value(userId),
       id = Value(id),
       queueJson = Value(queueJson),
       cursor = Value(cursor),
       reviewedCount = Value(reviewedCount),
       againCount = Value(againCount),
       phase = Value(phase),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<StudySessionRow> custom({
    Expression<String>? environmentId,
    Expression<String>? userId,
    Expression<String>? id,
    Expression<String>? subjectId,
    Expression<String>? lessonId,
    Expression<bool>? practiceOnly,
    Expression<String>? queueJson,
    Expression<int>? cursor,
    Expression<int>? reviewedCount,
    Expression<int>? againCount,
    Expression<String>? phase,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (environmentId != null) 'environment_id': environmentId,
      if (userId != null) 'user_id': userId,
      if (id != null) 'id': id,
      if (subjectId != null) 'subject_id': subjectId,
      if (lessonId != null) 'lesson_id': lessonId,
      if (practiceOnly != null) 'practice_only': practiceOnly,
      if (queueJson != null) 'queue_json': queueJson,
      if (cursor != null) 'cursor': cursor,
      if (reviewedCount != null) 'reviewed_count': reviewedCount,
      if (againCount != null) 'again_count': againCount,
      if (phase != null) 'phase': phase,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StudySessionsCompanion copyWith({
    Value<String>? environmentId,
    Value<String>? userId,
    Value<String>? id,
    Value<String?>? subjectId,
    Value<String?>? lessonId,
    Value<bool>? practiceOnly,
    Value<String>? queueJson,
    Value<int>? cursor,
    Value<int>? reviewedCount,
    Value<int>? againCount,
    Value<String>? phase,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return StudySessionsCompanion(
      environmentId: environmentId ?? this.environmentId,
      userId: userId ?? this.userId,
      id: id ?? this.id,
      subjectId: subjectId ?? this.subjectId,
      lessonId: lessonId ?? this.lessonId,
      practiceOnly: practiceOnly ?? this.practiceOnly,
      queueJson: queueJson ?? this.queueJson,
      cursor: cursor ?? this.cursor,
      reviewedCount: reviewedCount ?? this.reviewedCount,
      againCount: againCount ?? this.againCount,
      phase: phase ?? this.phase,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (environmentId.present) {
      map['environment_id'] = Variable<String>(environmentId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (subjectId.present) {
      map['subject_id'] = Variable<String>(subjectId.value);
    }
    if (lessonId.present) {
      map['lesson_id'] = Variable<String>(lessonId.value);
    }
    if (practiceOnly.present) {
      map['practice_only'] = Variable<bool>(practiceOnly.value);
    }
    if (queueJson.present) {
      map['queue_json'] = Variable<String>(queueJson.value);
    }
    if (cursor.present) {
      map['cursor'] = Variable<int>(cursor.value);
    }
    if (reviewedCount.present) {
      map['reviewed_count'] = Variable<int>(reviewedCount.value);
    }
    if (againCount.present) {
      map['again_count'] = Variable<int>(againCount.value);
    }
    if (phase.present) {
      map['phase'] = Variable<String>(phase.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StudySessionsCompanion(')
          ..write('environmentId: $environmentId, ')
          ..write('userId: $userId, ')
          ..write('id: $id, ')
          ..write('subjectId: $subjectId, ')
          ..write('lessonId: $lessonId, ')
          ..write('practiceOnly: $practiceOnly, ')
          ..write('queueJson: $queueJson, ')
          ..write('cursor: $cursor, ')
          ..write('reviewedCount: $reviewedCount, ')
          ..write('againCount: $againCount, ')
          ..write('phase: $phase, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RatingEventsTable extends RatingEvents
    with TableInfo<$RatingEventsTable, RatingEventRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RatingEventsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _environmentIdMeta = const VerificationMeta(
    'environmentId',
  );
  @override
  late final GeneratedColumn<String> environmentId = GeneratedColumn<String>(
    'environment_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _eventIdMeta = const VerificationMeta(
    'eventId',
  );
  @override
  late final GeneratedColumn<String> eventId = GeneratedColumn<String>(
    'event_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cardIdMeta = const VerificationMeta('cardId');
  @override
  late final GeneratedColumn<String> cardId = GeneratedColumn<String>(
    'card_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _expectedRevisionMeta = const VerificationMeta(
    'expectedRevision',
  );
  @override
  late final GeneratedColumn<int> expectedRevision = GeneratedColumn<int>(
    'expected_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _gradeMeta = const VerificationMeta('grade');
  @override
  late final GeneratedColumn<String> grade = GeneratedColumn<String>(
    'grade',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _appliedAtMeta = const VerificationMeta(
    'appliedAt',
  );
  @override
  late final GeneratedColumn<int> appliedAt = GeneratedColumn<int>(
    'applied_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _resultEaseMeta = const VerificationMeta(
    'resultEase',
  );
  @override
  late final GeneratedColumn<double> resultEase = GeneratedColumn<double>(
    'result_ease',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _resultIntervalDaysMeta =
      const VerificationMeta('resultIntervalDays');
  @override
  late final GeneratedColumn<int> resultIntervalDays = GeneratedColumn<int>(
    'result_interval_days',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _resultRepsMeta = const VerificationMeta(
    'resultReps',
  );
  @override
  late final GeneratedColumn<int> resultReps = GeneratedColumn<int>(
    'result_reps',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _resultLapsesMeta = const VerificationMeta(
    'resultLapses',
  );
  @override
  late final GeneratedColumn<int> resultLapses = GeneratedColumn<int>(
    'result_lapses',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _resultPhaseMeta = const VerificationMeta(
    'resultPhase',
  );
  @override
  late final GeneratedColumn<String> resultPhase = GeneratedColumn<String>(
    'result_phase',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _resultDueAtMeta = const VerificationMeta(
    'resultDueAt',
  );
  @override
  late final GeneratedColumn<int> resultDueAt = GeneratedColumn<int>(
    'result_due_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    environmentId,
    userId,
    eventId,
    sessionId,
    cardId,
    expectedRevision,
    grade,
    appliedAt,
    resultEase,
    resultIntervalDays,
    resultReps,
    resultLapses,
    resultPhase,
    resultDueAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'rating_events';
  @override
  VerificationContext validateIntegrity(
    Insertable<RatingEventRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('environment_id')) {
      context.handle(
        _environmentIdMeta,
        environmentId.isAcceptableOrUnknown(
          data['environment_id']!,
          _environmentIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_environmentIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('event_id')) {
      context.handle(
        _eventIdMeta,
        eventId.isAcceptableOrUnknown(data['event_id']!, _eventIdMeta),
      );
    } else if (isInserting) {
      context.missing(_eventIdMeta);
    }
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('card_id')) {
      context.handle(
        _cardIdMeta,
        cardId.isAcceptableOrUnknown(data['card_id']!, _cardIdMeta),
      );
    } else if (isInserting) {
      context.missing(_cardIdMeta);
    }
    if (data.containsKey('expected_revision')) {
      context.handle(
        _expectedRevisionMeta,
        expectedRevision.isAcceptableOrUnknown(
          data['expected_revision']!,
          _expectedRevisionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_expectedRevisionMeta);
    }
    if (data.containsKey('grade')) {
      context.handle(
        _gradeMeta,
        grade.isAcceptableOrUnknown(data['grade']!, _gradeMeta),
      );
    } else if (isInserting) {
      context.missing(_gradeMeta);
    }
    if (data.containsKey('applied_at')) {
      context.handle(
        _appliedAtMeta,
        appliedAt.isAcceptableOrUnknown(data['applied_at']!, _appliedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_appliedAtMeta);
    }
    if (data.containsKey('result_ease')) {
      context.handle(
        _resultEaseMeta,
        resultEase.isAcceptableOrUnknown(data['result_ease']!, _resultEaseMeta),
      );
    } else if (isInserting) {
      context.missing(_resultEaseMeta);
    }
    if (data.containsKey('result_interval_days')) {
      context.handle(
        _resultIntervalDaysMeta,
        resultIntervalDays.isAcceptableOrUnknown(
          data['result_interval_days']!,
          _resultIntervalDaysMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_resultIntervalDaysMeta);
    }
    if (data.containsKey('result_reps')) {
      context.handle(
        _resultRepsMeta,
        resultReps.isAcceptableOrUnknown(data['result_reps']!, _resultRepsMeta),
      );
    } else if (isInserting) {
      context.missing(_resultRepsMeta);
    }
    if (data.containsKey('result_lapses')) {
      context.handle(
        _resultLapsesMeta,
        resultLapses.isAcceptableOrUnknown(
          data['result_lapses']!,
          _resultLapsesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_resultLapsesMeta);
    }
    if (data.containsKey('result_phase')) {
      context.handle(
        _resultPhaseMeta,
        resultPhase.isAcceptableOrUnknown(
          data['result_phase']!,
          _resultPhaseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_resultPhaseMeta);
    }
    if (data.containsKey('result_due_at')) {
      context.handle(
        _resultDueAtMeta,
        resultDueAt.isAcceptableOrUnknown(
          data['result_due_at']!,
          _resultDueAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_resultDueAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {environmentId, userId, eventId};
  @override
  RatingEventRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RatingEventRow(
      environmentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}environment_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      eventId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}event_id'],
      )!,
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      cardId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}card_id'],
      )!,
      expectedRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}expected_revision'],
      )!,
      grade: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}grade'],
      )!,
      appliedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}applied_at'],
      )!,
      resultEase: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}result_ease'],
      )!,
      resultIntervalDays: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}result_interval_days'],
      )!,
      resultReps: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}result_reps'],
      )!,
      resultLapses: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}result_lapses'],
      )!,
      resultPhase: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}result_phase'],
      )!,
      resultDueAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}result_due_at'],
      )!,
    );
  }

  @override
  $RatingEventsTable createAlias(String alias) {
    return $RatingEventsTable(attachedDatabase, alias);
  }
}

class RatingEventRow extends DataClass implements Insertable<RatingEventRow> {
  final String environmentId;
  final String userId;

  /// Supplied by the caller, so replaying the same rating event is a no-op even
  /// after a crash between the state write and the session advance.
  final String eventId;
  final String sessionId;
  final String cardId;

  /// The schedule revision the rating was computed against.
  final int expectedRevision;
  final String grade;
  final int appliedAt;
  final double resultEase;
  final int resultIntervalDays;
  final int resultReps;
  final int resultLapses;
  final String resultPhase;
  final int resultDueAt;
  const RatingEventRow({
    required this.environmentId,
    required this.userId,
    required this.eventId,
    required this.sessionId,
    required this.cardId,
    required this.expectedRevision,
    required this.grade,
    required this.appliedAt,
    required this.resultEase,
    required this.resultIntervalDays,
    required this.resultReps,
    required this.resultLapses,
    required this.resultPhase,
    required this.resultDueAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['environment_id'] = Variable<String>(environmentId);
    map['user_id'] = Variable<String>(userId);
    map['event_id'] = Variable<String>(eventId);
    map['session_id'] = Variable<String>(sessionId);
    map['card_id'] = Variable<String>(cardId);
    map['expected_revision'] = Variable<int>(expectedRevision);
    map['grade'] = Variable<String>(grade);
    map['applied_at'] = Variable<int>(appliedAt);
    map['result_ease'] = Variable<double>(resultEase);
    map['result_interval_days'] = Variable<int>(resultIntervalDays);
    map['result_reps'] = Variable<int>(resultReps);
    map['result_lapses'] = Variable<int>(resultLapses);
    map['result_phase'] = Variable<String>(resultPhase);
    map['result_due_at'] = Variable<int>(resultDueAt);
    return map;
  }

  RatingEventsCompanion toCompanion(bool nullToAbsent) {
    return RatingEventsCompanion(
      environmentId: Value(environmentId),
      userId: Value(userId),
      eventId: Value(eventId),
      sessionId: Value(sessionId),
      cardId: Value(cardId),
      expectedRevision: Value(expectedRevision),
      grade: Value(grade),
      appliedAt: Value(appliedAt),
      resultEase: Value(resultEase),
      resultIntervalDays: Value(resultIntervalDays),
      resultReps: Value(resultReps),
      resultLapses: Value(resultLapses),
      resultPhase: Value(resultPhase),
      resultDueAt: Value(resultDueAt),
    );
  }

  factory RatingEventRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RatingEventRow(
      environmentId: serializer.fromJson<String>(json['environmentId']),
      userId: serializer.fromJson<String>(json['userId']),
      eventId: serializer.fromJson<String>(json['eventId']),
      sessionId: serializer.fromJson<String>(json['sessionId']),
      cardId: serializer.fromJson<String>(json['cardId']),
      expectedRevision: serializer.fromJson<int>(json['expectedRevision']),
      grade: serializer.fromJson<String>(json['grade']),
      appliedAt: serializer.fromJson<int>(json['appliedAt']),
      resultEase: serializer.fromJson<double>(json['resultEase']),
      resultIntervalDays: serializer.fromJson<int>(json['resultIntervalDays']),
      resultReps: serializer.fromJson<int>(json['resultReps']),
      resultLapses: serializer.fromJson<int>(json['resultLapses']),
      resultPhase: serializer.fromJson<String>(json['resultPhase']),
      resultDueAt: serializer.fromJson<int>(json['resultDueAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'environmentId': serializer.toJson<String>(environmentId),
      'userId': serializer.toJson<String>(userId),
      'eventId': serializer.toJson<String>(eventId),
      'sessionId': serializer.toJson<String>(sessionId),
      'cardId': serializer.toJson<String>(cardId),
      'expectedRevision': serializer.toJson<int>(expectedRevision),
      'grade': serializer.toJson<String>(grade),
      'appliedAt': serializer.toJson<int>(appliedAt),
      'resultEase': serializer.toJson<double>(resultEase),
      'resultIntervalDays': serializer.toJson<int>(resultIntervalDays),
      'resultReps': serializer.toJson<int>(resultReps),
      'resultLapses': serializer.toJson<int>(resultLapses),
      'resultPhase': serializer.toJson<String>(resultPhase),
      'resultDueAt': serializer.toJson<int>(resultDueAt),
    };
  }

  RatingEventRow copyWith({
    String? environmentId,
    String? userId,
    String? eventId,
    String? sessionId,
    String? cardId,
    int? expectedRevision,
    String? grade,
    int? appliedAt,
    double? resultEase,
    int? resultIntervalDays,
    int? resultReps,
    int? resultLapses,
    String? resultPhase,
    int? resultDueAt,
  }) => RatingEventRow(
    environmentId: environmentId ?? this.environmentId,
    userId: userId ?? this.userId,
    eventId: eventId ?? this.eventId,
    sessionId: sessionId ?? this.sessionId,
    cardId: cardId ?? this.cardId,
    expectedRevision: expectedRevision ?? this.expectedRevision,
    grade: grade ?? this.grade,
    appliedAt: appliedAt ?? this.appliedAt,
    resultEase: resultEase ?? this.resultEase,
    resultIntervalDays: resultIntervalDays ?? this.resultIntervalDays,
    resultReps: resultReps ?? this.resultReps,
    resultLapses: resultLapses ?? this.resultLapses,
    resultPhase: resultPhase ?? this.resultPhase,
    resultDueAt: resultDueAt ?? this.resultDueAt,
  );
  RatingEventRow copyWithCompanion(RatingEventsCompanion data) {
    return RatingEventRow(
      environmentId: data.environmentId.present
          ? data.environmentId.value
          : this.environmentId,
      userId: data.userId.present ? data.userId.value : this.userId,
      eventId: data.eventId.present ? data.eventId.value : this.eventId,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      cardId: data.cardId.present ? data.cardId.value : this.cardId,
      expectedRevision: data.expectedRevision.present
          ? data.expectedRevision.value
          : this.expectedRevision,
      grade: data.grade.present ? data.grade.value : this.grade,
      appliedAt: data.appliedAt.present ? data.appliedAt.value : this.appliedAt,
      resultEase: data.resultEase.present
          ? data.resultEase.value
          : this.resultEase,
      resultIntervalDays: data.resultIntervalDays.present
          ? data.resultIntervalDays.value
          : this.resultIntervalDays,
      resultReps: data.resultReps.present
          ? data.resultReps.value
          : this.resultReps,
      resultLapses: data.resultLapses.present
          ? data.resultLapses.value
          : this.resultLapses,
      resultPhase: data.resultPhase.present
          ? data.resultPhase.value
          : this.resultPhase,
      resultDueAt: data.resultDueAt.present
          ? data.resultDueAt.value
          : this.resultDueAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RatingEventRow(')
          ..write('environmentId: $environmentId, ')
          ..write('userId: $userId, ')
          ..write('eventId: $eventId, ')
          ..write('sessionId: $sessionId, ')
          ..write('cardId: $cardId, ')
          ..write('expectedRevision: $expectedRevision, ')
          ..write('grade: $grade, ')
          ..write('appliedAt: $appliedAt, ')
          ..write('resultEase: $resultEase, ')
          ..write('resultIntervalDays: $resultIntervalDays, ')
          ..write('resultReps: $resultReps, ')
          ..write('resultLapses: $resultLapses, ')
          ..write('resultPhase: $resultPhase, ')
          ..write('resultDueAt: $resultDueAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    environmentId,
    userId,
    eventId,
    sessionId,
    cardId,
    expectedRevision,
    grade,
    appliedAt,
    resultEase,
    resultIntervalDays,
    resultReps,
    resultLapses,
    resultPhase,
    resultDueAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RatingEventRow &&
          other.environmentId == this.environmentId &&
          other.userId == this.userId &&
          other.eventId == this.eventId &&
          other.sessionId == this.sessionId &&
          other.cardId == this.cardId &&
          other.expectedRevision == this.expectedRevision &&
          other.grade == this.grade &&
          other.appliedAt == this.appliedAt &&
          other.resultEase == this.resultEase &&
          other.resultIntervalDays == this.resultIntervalDays &&
          other.resultReps == this.resultReps &&
          other.resultLapses == this.resultLapses &&
          other.resultPhase == this.resultPhase &&
          other.resultDueAt == this.resultDueAt);
}

class RatingEventsCompanion extends UpdateCompanion<RatingEventRow> {
  final Value<String> environmentId;
  final Value<String> userId;
  final Value<String> eventId;
  final Value<String> sessionId;
  final Value<String> cardId;
  final Value<int> expectedRevision;
  final Value<String> grade;
  final Value<int> appliedAt;
  final Value<double> resultEase;
  final Value<int> resultIntervalDays;
  final Value<int> resultReps;
  final Value<int> resultLapses;
  final Value<String> resultPhase;
  final Value<int> resultDueAt;
  final Value<int> rowid;
  const RatingEventsCompanion({
    this.environmentId = const Value.absent(),
    this.userId = const Value.absent(),
    this.eventId = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.cardId = const Value.absent(),
    this.expectedRevision = const Value.absent(),
    this.grade = const Value.absent(),
    this.appliedAt = const Value.absent(),
    this.resultEase = const Value.absent(),
    this.resultIntervalDays = const Value.absent(),
    this.resultReps = const Value.absent(),
    this.resultLapses = const Value.absent(),
    this.resultPhase = const Value.absent(),
    this.resultDueAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RatingEventsCompanion.insert({
    required String environmentId,
    required String userId,
    required String eventId,
    required String sessionId,
    required String cardId,
    required int expectedRevision,
    required String grade,
    required int appliedAt,
    required double resultEase,
    required int resultIntervalDays,
    required int resultReps,
    required int resultLapses,
    required String resultPhase,
    required int resultDueAt,
    this.rowid = const Value.absent(),
  }) : environmentId = Value(environmentId),
       userId = Value(userId),
       eventId = Value(eventId),
       sessionId = Value(sessionId),
       cardId = Value(cardId),
       expectedRevision = Value(expectedRevision),
       grade = Value(grade),
       appliedAt = Value(appliedAt),
       resultEase = Value(resultEase),
       resultIntervalDays = Value(resultIntervalDays),
       resultReps = Value(resultReps),
       resultLapses = Value(resultLapses),
       resultPhase = Value(resultPhase),
       resultDueAt = Value(resultDueAt);
  static Insertable<RatingEventRow> custom({
    Expression<String>? environmentId,
    Expression<String>? userId,
    Expression<String>? eventId,
    Expression<String>? sessionId,
    Expression<String>? cardId,
    Expression<int>? expectedRevision,
    Expression<String>? grade,
    Expression<int>? appliedAt,
    Expression<double>? resultEase,
    Expression<int>? resultIntervalDays,
    Expression<int>? resultReps,
    Expression<int>? resultLapses,
    Expression<String>? resultPhase,
    Expression<int>? resultDueAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (environmentId != null) 'environment_id': environmentId,
      if (userId != null) 'user_id': userId,
      if (eventId != null) 'event_id': eventId,
      if (sessionId != null) 'session_id': sessionId,
      if (cardId != null) 'card_id': cardId,
      if (expectedRevision != null) 'expected_revision': expectedRevision,
      if (grade != null) 'grade': grade,
      if (appliedAt != null) 'applied_at': appliedAt,
      if (resultEase != null) 'result_ease': resultEase,
      if (resultIntervalDays != null)
        'result_interval_days': resultIntervalDays,
      if (resultReps != null) 'result_reps': resultReps,
      if (resultLapses != null) 'result_lapses': resultLapses,
      if (resultPhase != null) 'result_phase': resultPhase,
      if (resultDueAt != null) 'result_due_at': resultDueAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RatingEventsCompanion copyWith({
    Value<String>? environmentId,
    Value<String>? userId,
    Value<String>? eventId,
    Value<String>? sessionId,
    Value<String>? cardId,
    Value<int>? expectedRevision,
    Value<String>? grade,
    Value<int>? appliedAt,
    Value<double>? resultEase,
    Value<int>? resultIntervalDays,
    Value<int>? resultReps,
    Value<int>? resultLapses,
    Value<String>? resultPhase,
    Value<int>? resultDueAt,
    Value<int>? rowid,
  }) {
    return RatingEventsCompanion(
      environmentId: environmentId ?? this.environmentId,
      userId: userId ?? this.userId,
      eventId: eventId ?? this.eventId,
      sessionId: sessionId ?? this.sessionId,
      cardId: cardId ?? this.cardId,
      expectedRevision: expectedRevision ?? this.expectedRevision,
      grade: grade ?? this.grade,
      appliedAt: appliedAt ?? this.appliedAt,
      resultEase: resultEase ?? this.resultEase,
      resultIntervalDays: resultIntervalDays ?? this.resultIntervalDays,
      resultReps: resultReps ?? this.resultReps,
      resultLapses: resultLapses ?? this.resultLapses,
      resultPhase: resultPhase ?? this.resultPhase,
      resultDueAt: resultDueAt ?? this.resultDueAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (environmentId.present) {
      map['environment_id'] = Variable<String>(environmentId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (eventId.present) {
      map['event_id'] = Variable<String>(eventId.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (cardId.present) {
      map['card_id'] = Variable<String>(cardId.value);
    }
    if (expectedRevision.present) {
      map['expected_revision'] = Variable<int>(expectedRevision.value);
    }
    if (grade.present) {
      map['grade'] = Variable<String>(grade.value);
    }
    if (appliedAt.present) {
      map['applied_at'] = Variable<int>(appliedAt.value);
    }
    if (resultEase.present) {
      map['result_ease'] = Variable<double>(resultEase.value);
    }
    if (resultIntervalDays.present) {
      map['result_interval_days'] = Variable<int>(resultIntervalDays.value);
    }
    if (resultReps.present) {
      map['result_reps'] = Variable<int>(resultReps.value);
    }
    if (resultLapses.present) {
      map['result_lapses'] = Variable<int>(resultLapses.value);
    }
    if (resultPhase.present) {
      map['result_phase'] = Variable<String>(resultPhase.value);
    }
    if (resultDueAt.present) {
      map['result_due_at'] = Variable<int>(resultDueAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RatingEventsCompanion(')
          ..write('environmentId: $environmentId, ')
          ..write('userId: $userId, ')
          ..write('eventId: $eventId, ')
          ..write('sessionId: $sessionId, ')
          ..write('cardId: $cardId, ')
          ..write('expectedRevision: $expectedRevision, ')
          ..write('grade: $grade, ')
          ..write('appliedAt: $appliedAt, ')
          ..write('resultEase: $resultEase, ')
          ..write('resultIntervalDays: $resultIntervalDays, ')
          ..write('resultReps: $resultReps, ')
          ..write('resultLapses: $resultLapses, ')
          ..write('resultPhase: $resultPhase, ')
          ..write('resultDueAt: $resultDueAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TutorMessagesTable extends TutorMessages
    with TableInfo<$TutorMessagesTable, TutorMessageRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TutorMessagesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _environmentIdMeta = const VerificationMeta(
    'environmentId',
  );
  @override
  late final GeneratedColumn<String> environmentId = GeneratedColumn<String>(
    'environment_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _subjectIdMeta = const VerificationMeta(
    'subjectId',
  );
  @override
  late final GeneratedColumn<String> subjectId = GeneratedColumn<String>(
    'subject_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pinnedLessonIdMeta = const VerificationMeta(
    'pinnedLessonId',
  );
  @override
  late final GeneratedColumn<String> pinnedLessonId = GeneratedColumn<String>(
    'pinned_lesson_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _roleMeta = const VerificationMeta('role');
  @override
  late final GeneratedColumn<String> role = GeneratedColumn<String>(
    'role',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _citationsJsonMeta = const VerificationMeta(
    'citationsJson',
  );
  @override
  late final GeneratedColumn<String> citationsJson = GeneratedColumn<String>(
    'citations_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deliveryMeta = const VerificationMeta(
    'delivery',
  );
  @override
  late final GeneratedColumn<String> delivery = GeneratedColumn<String>(
    'delivery',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _operationKeyMeta = const VerificationMeta(
    'operationKey',
  );
  @override
  late final GeneratedColumn<String> operationKey = GeneratedColumn<String>(
    'operation_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    environmentId,
    userId,
    id,
    subjectId,
    pinnedLessonId,
    role,
    body,
    citationsJson,
    delivery,
    operationKey,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tutor_messages';
  @override
  VerificationContext validateIntegrity(
    Insertable<TutorMessageRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('environment_id')) {
      context.handle(
        _environmentIdMeta,
        environmentId.isAcceptableOrUnknown(
          data['environment_id']!,
          _environmentIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_environmentIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('subject_id')) {
      context.handle(
        _subjectIdMeta,
        subjectId.isAcceptableOrUnknown(data['subject_id']!, _subjectIdMeta),
      );
    } else if (isInserting) {
      context.missing(_subjectIdMeta);
    }
    if (data.containsKey('pinned_lesson_id')) {
      context.handle(
        _pinnedLessonIdMeta,
        pinnedLessonId.isAcceptableOrUnknown(
          data['pinned_lesson_id']!,
          _pinnedLessonIdMeta,
        ),
      );
    }
    if (data.containsKey('role')) {
      context.handle(
        _roleMeta,
        role.isAcceptableOrUnknown(data['role']!, _roleMeta),
      );
    } else if (isInserting) {
      context.missing(_roleMeta);
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    } else if (isInserting) {
      context.missing(_bodyMeta);
    }
    if (data.containsKey('citations_json')) {
      context.handle(
        _citationsJsonMeta,
        citationsJson.isAcceptableOrUnknown(
          data['citations_json']!,
          _citationsJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_citationsJsonMeta);
    }
    if (data.containsKey('delivery')) {
      context.handle(
        _deliveryMeta,
        delivery.isAcceptableOrUnknown(data['delivery']!, _deliveryMeta),
      );
    } else if (isInserting) {
      context.missing(_deliveryMeta);
    }
    if (data.containsKey('operation_key')) {
      context.handle(
        _operationKeyMeta,
        operationKey.isAcceptableOrUnknown(
          data['operation_key']!,
          _operationKeyMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {environmentId, userId, id};
  @override
  TutorMessageRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TutorMessageRow(
      environmentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}environment_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      subjectId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subject_id'],
      )!,
      pinnedLessonId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pinned_lesson_id'],
      ),
      role: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}role'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      )!,
      citationsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}citations_json'],
      )!,
      delivery: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}delivery'],
      )!,
      operationKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}operation_key'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $TutorMessagesTable createAlias(String alias) {
    return $TutorMessagesTable(attachedDatabase, alias);
  }
}

class TutorMessageRow extends DataClass implements Insertable<TutorMessageRow> {
  final String environmentId;
  final String userId;
  final String id;
  final String subjectId;
  final String? pinnedLessonId;

  /// 'user' | 'assistant'
  final String role;
  final String body;
  final String citationsJson;
  final String delivery;
  final String? operationKey;
  final int createdAt;
  const TutorMessageRow({
    required this.environmentId,
    required this.userId,
    required this.id,
    required this.subjectId,
    this.pinnedLessonId,
    required this.role,
    required this.body,
    required this.citationsJson,
    required this.delivery,
    this.operationKey,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['environment_id'] = Variable<String>(environmentId);
    map['user_id'] = Variable<String>(userId);
    map['id'] = Variable<String>(id);
    map['subject_id'] = Variable<String>(subjectId);
    if (!nullToAbsent || pinnedLessonId != null) {
      map['pinned_lesson_id'] = Variable<String>(pinnedLessonId);
    }
    map['role'] = Variable<String>(role);
    map['body'] = Variable<String>(body);
    map['citations_json'] = Variable<String>(citationsJson);
    map['delivery'] = Variable<String>(delivery);
    if (!nullToAbsent || operationKey != null) {
      map['operation_key'] = Variable<String>(operationKey);
    }
    map['created_at'] = Variable<int>(createdAt);
    return map;
  }

  TutorMessagesCompanion toCompanion(bool nullToAbsent) {
    return TutorMessagesCompanion(
      environmentId: Value(environmentId),
      userId: Value(userId),
      id: Value(id),
      subjectId: Value(subjectId),
      pinnedLessonId: pinnedLessonId == null && nullToAbsent
          ? const Value.absent()
          : Value(pinnedLessonId),
      role: Value(role),
      body: Value(body),
      citationsJson: Value(citationsJson),
      delivery: Value(delivery),
      operationKey: operationKey == null && nullToAbsent
          ? const Value.absent()
          : Value(operationKey),
      createdAt: Value(createdAt),
    );
  }

  factory TutorMessageRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TutorMessageRow(
      environmentId: serializer.fromJson<String>(json['environmentId']),
      userId: serializer.fromJson<String>(json['userId']),
      id: serializer.fromJson<String>(json['id']),
      subjectId: serializer.fromJson<String>(json['subjectId']),
      pinnedLessonId: serializer.fromJson<String?>(json['pinnedLessonId']),
      role: serializer.fromJson<String>(json['role']),
      body: serializer.fromJson<String>(json['body']),
      citationsJson: serializer.fromJson<String>(json['citationsJson']),
      delivery: serializer.fromJson<String>(json['delivery']),
      operationKey: serializer.fromJson<String?>(json['operationKey']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'environmentId': serializer.toJson<String>(environmentId),
      'userId': serializer.toJson<String>(userId),
      'id': serializer.toJson<String>(id),
      'subjectId': serializer.toJson<String>(subjectId),
      'pinnedLessonId': serializer.toJson<String?>(pinnedLessonId),
      'role': serializer.toJson<String>(role),
      'body': serializer.toJson<String>(body),
      'citationsJson': serializer.toJson<String>(citationsJson),
      'delivery': serializer.toJson<String>(delivery),
      'operationKey': serializer.toJson<String?>(operationKey),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  TutorMessageRow copyWith({
    String? environmentId,
    String? userId,
    String? id,
    String? subjectId,
    Value<String?> pinnedLessonId = const Value.absent(),
    String? role,
    String? body,
    String? citationsJson,
    String? delivery,
    Value<String?> operationKey = const Value.absent(),
    int? createdAt,
  }) => TutorMessageRow(
    environmentId: environmentId ?? this.environmentId,
    userId: userId ?? this.userId,
    id: id ?? this.id,
    subjectId: subjectId ?? this.subjectId,
    pinnedLessonId: pinnedLessonId.present
        ? pinnedLessonId.value
        : this.pinnedLessonId,
    role: role ?? this.role,
    body: body ?? this.body,
    citationsJson: citationsJson ?? this.citationsJson,
    delivery: delivery ?? this.delivery,
    operationKey: operationKey.present ? operationKey.value : this.operationKey,
    createdAt: createdAt ?? this.createdAt,
  );
  TutorMessageRow copyWithCompanion(TutorMessagesCompanion data) {
    return TutorMessageRow(
      environmentId: data.environmentId.present
          ? data.environmentId.value
          : this.environmentId,
      userId: data.userId.present ? data.userId.value : this.userId,
      id: data.id.present ? data.id.value : this.id,
      subjectId: data.subjectId.present ? data.subjectId.value : this.subjectId,
      pinnedLessonId: data.pinnedLessonId.present
          ? data.pinnedLessonId.value
          : this.pinnedLessonId,
      role: data.role.present ? data.role.value : this.role,
      body: data.body.present ? data.body.value : this.body,
      citationsJson: data.citationsJson.present
          ? data.citationsJson.value
          : this.citationsJson,
      delivery: data.delivery.present ? data.delivery.value : this.delivery,
      operationKey: data.operationKey.present
          ? data.operationKey.value
          : this.operationKey,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TutorMessageRow(')
          ..write('environmentId: $environmentId, ')
          ..write('userId: $userId, ')
          ..write('id: $id, ')
          ..write('subjectId: $subjectId, ')
          ..write('pinnedLessonId: $pinnedLessonId, ')
          ..write('role: $role, ')
          ..write('body: $body, ')
          ..write('citationsJson: $citationsJson, ')
          ..write('delivery: $delivery, ')
          ..write('operationKey: $operationKey, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    environmentId,
    userId,
    id,
    subjectId,
    pinnedLessonId,
    role,
    body,
    citationsJson,
    delivery,
    operationKey,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TutorMessageRow &&
          other.environmentId == this.environmentId &&
          other.userId == this.userId &&
          other.id == this.id &&
          other.subjectId == this.subjectId &&
          other.pinnedLessonId == this.pinnedLessonId &&
          other.role == this.role &&
          other.body == this.body &&
          other.citationsJson == this.citationsJson &&
          other.delivery == this.delivery &&
          other.operationKey == this.operationKey &&
          other.createdAt == this.createdAt);
}

class TutorMessagesCompanion extends UpdateCompanion<TutorMessageRow> {
  final Value<String> environmentId;
  final Value<String> userId;
  final Value<String> id;
  final Value<String> subjectId;
  final Value<String?> pinnedLessonId;
  final Value<String> role;
  final Value<String> body;
  final Value<String> citationsJson;
  final Value<String> delivery;
  final Value<String?> operationKey;
  final Value<int> createdAt;
  final Value<int> rowid;
  const TutorMessagesCompanion({
    this.environmentId = const Value.absent(),
    this.userId = const Value.absent(),
    this.id = const Value.absent(),
    this.subjectId = const Value.absent(),
    this.pinnedLessonId = const Value.absent(),
    this.role = const Value.absent(),
    this.body = const Value.absent(),
    this.citationsJson = const Value.absent(),
    this.delivery = const Value.absent(),
    this.operationKey = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TutorMessagesCompanion.insert({
    required String environmentId,
    required String userId,
    required String id,
    required String subjectId,
    this.pinnedLessonId = const Value.absent(),
    required String role,
    required String body,
    required String citationsJson,
    required String delivery,
    this.operationKey = const Value.absent(),
    required int createdAt,
    this.rowid = const Value.absent(),
  }) : environmentId = Value(environmentId),
       userId = Value(userId),
       id = Value(id),
       subjectId = Value(subjectId),
       role = Value(role),
       body = Value(body),
       citationsJson = Value(citationsJson),
       delivery = Value(delivery),
       createdAt = Value(createdAt);
  static Insertable<TutorMessageRow> custom({
    Expression<String>? environmentId,
    Expression<String>? userId,
    Expression<String>? id,
    Expression<String>? subjectId,
    Expression<String>? pinnedLessonId,
    Expression<String>? role,
    Expression<String>? body,
    Expression<String>? citationsJson,
    Expression<String>? delivery,
    Expression<String>? operationKey,
    Expression<int>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (environmentId != null) 'environment_id': environmentId,
      if (userId != null) 'user_id': userId,
      if (id != null) 'id': id,
      if (subjectId != null) 'subject_id': subjectId,
      if (pinnedLessonId != null) 'pinned_lesson_id': pinnedLessonId,
      if (role != null) 'role': role,
      if (body != null) 'body': body,
      if (citationsJson != null) 'citations_json': citationsJson,
      if (delivery != null) 'delivery': delivery,
      if (operationKey != null) 'operation_key': operationKey,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TutorMessagesCompanion copyWith({
    Value<String>? environmentId,
    Value<String>? userId,
    Value<String>? id,
    Value<String>? subjectId,
    Value<String?>? pinnedLessonId,
    Value<String>? role,
    Value<String>? body,
    Value<String>? citationsJson,
    Value<String>? delivery,
    Value<String?>? operationKey,
    Value<int>? createdAt,
    Value<int>? rowid,
  }) {
    return TutorMessagesCompanion(
      environmentId: environmentId ?? this.environmentId,
      userId: userId ?? this.userId,
      id: id ?? this.id,
      subjectId: subjectId ?? this.subjectId,
      pinnedLessonId: pinnedLessonId ?? this.pinnedLessonId,
      role: role ?? this.role,
      body: body ?? this.body,
      citationsJson: citationsJson ?? this.citationsJson,
      delivery: delivery ?? this.delivery,
      operationKey: operationKey ?? this.operationKey,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (environmentId.present) {
      map['environment_id'] = Variable<String>(environmentId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (subjectId.present) {
      map['subject_id'] = Variable<String>(subjectId.value);
    }
    if (pinnedLessonId.present) {
      map['pinned_lesson_id'] = Variable<String>(pinnedLessonId.value);
    }
    if (role.present) {
      map['role'] = Variable<String>(role.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (citationsJson.present) {
      map['citations_json'] = Variable<String>(citationsJson.value);
    }
    if (delivery.present) {
      map['delivery'] = Variable<String>(delivery.value);
    }
    if (operationKey.present) {
      map['operation_key'] = Variable<String>(operationKey.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TutorMessagesCompanion(')
          ..write('environmentId: $environmentId, ')
          ..write('userId: $userId, ')
          ..write('id: $id, ')
          ..write('subjectId: $subjectId, ')
          ..write('pinnedLessonId: $pinnedLessonId, ')
          ..write('role: $role, ')
          ..write('body: $body, ')
          ..write('citationsJson: $citationsJson, ')
          ..write('delivery: $delivery, ')
          ..write('operationKey: $operationKey, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PendingAiOperationsTable extends PendingAiOperations
    with TableInfo<$PendingAiOperationsTable, PendingAiOperationRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PendingAiOperationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _environmentIdMeta = const VerificationMeta(
    'environmentId',
  );
  @override
  late final GeneratedColumn<String> environmentId = GeneratedColumn<String>(
    'environment_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _operationKeyMeta = const VerificationMeta(
    'operationKey',
  );
  @override
  late final GeneratedColumn<String> operationKey = GeneratedColumn<String>(
    'operation_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _featureMeta = const VerificationMeta(
    'feature',
  );
  @override
  late final GeneratedColumn<String> feature = GeneratedColumn<String>(
    'feature',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _requestJsonMeta = const VerificationMeta(
    'requestJson',
  );
  @override
  late final GeneratedColumn<String> requestJson = GeneratedColumn<String>(
    'request_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _quoteReferenceMeta = const VerificationMeta(
    'quoteReference',
  );
  @override
  late final GeneratedColumn<String> quoteReference = GeneratedColumn<String>(
    'quote_reference',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serverOperationIdMeta = const VerificationMeta(
    'serverOperationId',
  );
  @override
  late final GeneratedColumn<String> serverOperationId =
      GeneratedColumn<String>(
        'server_operation_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _serverResultIdMeta = const VerificationMeta(
    'serverResultId',
  );
  @override
  late final GeneratedColumn<String> serverResultId = GeneratedColumn<String>(
    'server_result_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    environmentId,
    userId,
    operationKey,
    feature,
    requestJson,
    quoteReference,
    status,
    serverOperationId,
    serverResultId,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pending_ai_operations';
  @override
  VerificationContext validateIntegrity(
    Insertable<PendingAiOperationRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('environment_id')) {
      context.handle(
        _environmentIdMeta,
        environmentId.isAcceptableOrUnknown(
          data['environment_id']!,
          _environmentIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_environmentIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('operation_key')) {
      context.handle(
        _operationKeyMeta,
        operationKey.isAcceptableOrUnknown(
          data['operation_key']!,
          _operationKeyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_operationKeyMeta);
    }
    if (data.containsKey('feature')) {
      context.handle(
        _featureMeta,
        feature.isAcceptableOrUnknown(data['feature']!, _featureMeta),
      );
    } else if (isInserting) {
      context.missing(_featureMeta);
    }
    if (data.containsKey('request_json')) {
      context.handle(
        _requestJsonMeta,
        requestJson.isAcceptableOrUnknown(
          data['request_json']!,
          _requestJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_requestJsonMeta);
    }
    if (data.containsKey('quote_reference')) {
      context.handle(
        _quoteReferenceMeta,
        quoteReference.isAcceptableOrUnknown(
          data['quote_reference']!,
          _quoteReferenceMeta,
        ),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('server_operation_id')) {
      context.handle(
        _serverOperationIdMeta,
        serverOperationId.isAcceptableOrUnknown(
          data['server_operation_id']!,
          _serverOperationIdMeta,
        ),
      );
    }
    if (data.containsKey('server_result_id')) {
      context.handle(
        _serverResultIdMeta,
        serverResultId.isAcceptableOrUnknown(
          data['server_result_id']!,
          _serverResultIdMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {environmentId, userId, operationKey};
  @override
  PendingAiOperationRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PendingAiOperationRow(
      environmentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}environment_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      operationKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}operation_key'],
      )!,
      feature: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}feature'],
      )!,
      requestJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}request_json'],
      )!,
      quoteReference: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}quote_reference'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      serverOperationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_operation_id'],
      ),
      serverResultId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_result_id'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $PendingAiOperationsTable createAlias(String alias) {
    return $PendingAiOperationsTable(attachedDatabase, alias);
  }
}

class PendingAiOperationRow extends DataClass
    implements Insertable<PendingAiOperationRow> {
  final String environmentId;
  final String userId;
  final String operationKey;

  /// 'practice' | 'tutor' | 'cards'
  final String feature;
  final String requestJson;
  final String? quoteReference;
  final String status;
  final String? serverOperationId;
  final String? serverResultId;
  final int createdAt;
  final int updatedAt;
  const PendingAiOperationRow({
    required this.environmentId,
    required this.userId,
    required this.operationKey,
    required this.feature,
    required this.requestJson,
    this.quoteReference,
    required this.status,
    this.serverOperationId,
    this.serverResultId,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['environment_id'] = Variable<String>(environmentId);
    map['user_id'] = Variable<String>(userId);
    map['operation_key'] = Variable<String>(operationKey);
    map['feature'] = Variable<String>(feature);
    map['request_json'] = Variable<String>(requestJson);
    if (!nullToAbsent || quoteReference != null) {
      map['quote_reference'] = Variable<String>(quoteReference);
    }
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || serverOperationId != null) {
      map['server_operation_id'] = Variable<String>(serverOperationId);
    }
    if (!nullToAbsent || serverResultId != null) {
      map['server_result_id'] = Variable<String>(serverResultId);
    }
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  PendingAiOperationsCompanion toCompanion(bool nullToAbsent) {
    return PendingAiOperationsCompanion(
      environmentId: Value(environmentId),
      userId: Value(userId),
      operationKey: Value(operationKey),
      feature: Value(feature),
      requestJson: Value(requestJson),
      quoteReference: quoteReference == null && nullToAbsent
          ? const Value.absent()
          : Value(quoteReference),
      status: Value(status),
      serverOperationId: serverOperationId == null && nullToAbsent
          ? const Value.absent()
          : Value(serverOperationId),
      serverResultId: serverResultId == null && nullToAbsent
          ? const Value.absent()
          : Value(serverResultId),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory PendingAiOperationRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PendingAiOperationRow(
      environmentId: serializer.fromJson<String>(json['environmentId']),
      userId: serializer.fromJson<String>(json['userId']),
      operationKey: serializer.fromJson<String>(json['operationKey']),
      feature: serializer.fromJson<String>(json['feature']),
      requestJson: serializer.fromJson<String>(json['requestJson']),
      quoteReference: serializer.fromJson<String?>(json['quoteReference']),
      status: serializer.fromJson<String>(json['status']),
      serverOperationId: serializer.fromJson<String?>(
        json['serverOperationId'],
      ),
      serverResultId: serializer.fromJson<String?>(json['serverResultId']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'environmentId': serializer.toJson<String>(environmentId),
      'userId': serializer.toJson<String>(userId),
      'operationKey': serializer.toJson<String>(operationKey),
      'feature': serializer.toJson<String>(feature),
      'requestJson': serializer.toJson<String>(requestJson),
      'quoteReference': serializer.toJson<String?>(quoteReference),
      'status': serializer.toJson<String>(status),
      'serverOperationId': serializer.toJson<String?>(serverOperationId),
      'serverResultId': serializer.toJson<String?>(serverResultId),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  PendingAiOperationRow copyWith({
    String? environmentId,
    String? userId,
    String? operationKey,
    String? feature,
    String? requestJson,
    Value<String?> quoteReference = const Value.absent(),
    String? status,
    Value<String?> serverOperationId = const Value.absent(),
    Value<String?> serverResultId = const Value.absent(),
    int? createdAt,
    int? updatedAt,
  }) => PendingAiOperationRow(
    environmentId: environmentId ?? this.environmentId,
    userId: userId ?? this.userId,
    operationKey: operationKey ?? this.operationKey,
    feature: feature ?? this.feature,
    requestJson: requestJson ?? this.requestJson,
    quoteReference: quoteReference.present
        ? quoteReference.value
        : this.quoteReference,
    status: status ?? this.status,
    serverOperationId: serverOperationId.present
        ? serverOperationId.value
        : this.serverOperationId,
    serverResultId: serverResultId.present
        ? serverResultId.value
        : this.serverResultId,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  PendingAiOperationRow copyWithCompanion(PendingAiOperationsCompanion data) {
    return PendingAiOperationRow(
      environmentId: data.environmentId.present
          ? data.environmentId.value
          : this.environmentId,
      userId: data.userId.present ? data.userId.value : this.userId,
      operationKey: data.operationKey.present
          ? data.operationKey.value
          : this.operationKey,
      feature: data.feature.present ? data.feature.value : this.feature,
      requestJson: data.requestJson.present
          ? data.requestJson.value
          : this.requestJson,
      quoteReference: data.quoteReference.present
          ? data.quoteReference.value
          : this.quoteReference,
      status: data.status.present ? data.status.value : this.status,
      serverOperationId: data.serverOperationId.present
          ? data.serverOperationId.value
          : this.serverOperationId,
      serverResultId: data.serverResultId.present
          ? data.serverResultId.value
          : this.serverResultId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PendingAiOperationRow(')
          ..write('environmentId: $environmentId, ')
          ..write('userId: $userId, ')
          ..write('operationKey: $operationKey, ')
          ..write('feature: $feature, ')
          ..write('requestJson: $requestJson, ')
          ..write('quoteReference: $quoteReference, ')
          ..write('status: $status, ')
          ..write('serverOperationId: $serverOperationId, ')
          ..write('serverResultId: $serverResultId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    environmentId,
    userId,
    operationKey,
    feature,
    requestJson,
    quoteReference,
    status,
    serverOperationId,
    serverResultId,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PendingAiOperationRow &&
          other.environmentId == this.environmentId &&
          other.userId == this.userId &&
          other.operationKey == this.operationKey &&
          other.feature == this.feature &&
          other.requestJson == this.requestJson &&
          other.quoteReference == this.quoteReference &&
          other.status == this.status &&
          other.serverOperationId == this.serverOperationId &&
          other.serverResultId == this.serverResultId &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class PendingAiOperationsCompanion
    extends UpdateCompanion<PendingAiOperationRow> {
  final Value<String> environmentId;
  final Value<String> userId;
  final Value<String> operationKey;
  final Value<String> feature;
  final Value<String> requestJson;
  final Value<String?> quoteReference;
  final Value<String> status;
  final Value<String?> serverOperationId;
  final Value<String?> serverResultId;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const PendingAiOperationsCompanion({
    this.environmentId = const Value.absent(),
    this.userId = const Value.absent(),
    this.operationKey = const Value.absent(),
    this.feature = const Value.absent(),
    this.requestJson = const Value.absent(),
    this.quoteReference = const Value.absent(),
    this.status = const Value.absent(),
    this.serverOperationId = const Value.absent(),
    this.serverResultId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PendingAiOperationsCompanion.insert({
    required String environmentId,
    required String userId,
    required String operationKey,
    required String feature,
    required String requestJson,
    this.quoteReference = const Value.absent(),
    required String status,
    this.serverOperationId = const Value.absent(),
    this.serverResultId = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : environmentId = Value(environmentId),
       userId = Value(userId),
       operationKey = Value(operationKey),
       feature = Value(feature),
       requestJson = Value(requestJson),
       status = Value(status),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<PendingAiOperationRow> custom({
    Expression<String>? environmentId,
    Expression<String>? userId,
    Expression<String>? operationKey,
    Expression<String>? feature,
    Expression<String>? requestJson,
    Expression<String>? quoteReference,
    Expression<String>? status,
    Expression<String>? serverOperationId,
    Expression<String>? serverResultId,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (environmentId != null) 'environment_id': environmentId,
      if (userId != null) 'user_id': userId,
      if (operationKey != null) 'operation_key': operationKey,
      if (feature != null) 'feature': feature,
      if (requestJson != null) 'request_json': requestJson,
      if (quoteReference != null) 'quote_reference': quoteReference,
      if (status != null) 'status': status,
      if (serverOperationId != null) 'server_operation_id': serverOperationId,
      if (serverResultId != null) 'server_result_id': serverResultId,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PendingAiOperationsCompanion copyWith({
    Value<String>? environmentId,
    Value<String>? userId,
    Value<String>? operationKey,
    Value<String>? feature,
    Value<String>? requestJson,
    Value<String?>? quoteReference,
    Value<String>? status,
    Value<String?>? serverOperationId,
    Value<String?>? serverResultId,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return PendingAiOperationsCompanion(
      environmentId: environmentId ?? this.environmentId,
      userId: userId ?? this.userId,
      operationKey: operationKey ?? this.operationKey,
      feature: feature ?? this.feature,
      requestJson: requestJson ?? this.requestJson,
      quoteReference: quoteReference ?? this.quoteReference,
      status: status ?? this.status,
      serverOperationId: serverOperationId ?? this.serverOperationId,
      serverResultId: serverResultId ?? this.serverResultId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (environmentId.present) {
      map['environment_id'] = Variable<String>(environmentId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (operationKey.present) {
      map['operation_key'] = Variable<String>(operationKey.value);
    }
    if (feature.present) {
      map['feature'] = Variable<String>(feature.value);
    }
    if (requestJson.present) {
      map['request_json'] = Variable<String>(requestJson.value);
    }
    if (quoteReference.present) {
      map['quote_reference'] = Variable<String>(quoteReference.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (serverOperationId.present) {
      map['server_operation_id'] = Variable<String>(serverOperationId.value);
    }
    if (serverResultId.present) {
      map['server_result_id'] = Variable<String>(serverResultId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PendingAiOperationsCompanion(')
          ..write('environmentId: $environmentId, ')
          ..write('userId: $userId, ')
          ..write('operationKey: $operationKey, ')
          ..write('feature: $feature, ')
          ..write('requestJson: $requestJson, ')
          ..write('quoteReference: $quoteReference, ')
          ..write('status: $status, ')
          ..write('serverOperationId: $serverOperationId, ')
          ..write('serverResultId: $serverResultId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AppliedAiResultsTable extends AppliedAiResults
    with TableInfo<$AppliedAiResultsTable, AppliedAiResultRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppliedAiResultsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _environmentIdMeta = const VerificationMeta(
    'environmentId',
  );
  @override
  late final GeneratedColumn<String> environmentId = GeneratedColumn<String>(
    'environment_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _featureMeta = const VerificationMeta(
    'feature',
  );
  @override
  late final GeneratedColumn<String> feature = GeneratedColumn<String>(
    'feature',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serverResultIdMeta = const VerificationMeta(
    'serverResultId',
  );
  @override
  late final GeneratedColumn<String> serverResultId = GeneratedColumn<String>(
    'server_result_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  @override
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _appliedAtMeta = const VerificationMeta(
    'appliedAt',
  );
  @override
  late final GeneratedColumn<int> appliedAt = GeneratedColumn<int>(
    'applied_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    environmentId,
    userId,
    feature,
    serverResultId,
    state,
    appliedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'applied_ai_results';
  @override
  VerificationContext validateIntegrity(
    Insertable<AppliedAiResultRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('environment_id')) {
      context.handle(
        _environmentIdMeta,
        environmentId.isAcceptableOrUnknown(
          data['environment_id']!,
          _environmentIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_environmentIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('feature')) {
      context.handle(
        _featureMeta,
        feature.isAcceptableOrUnknown(data['feature']!, _featureMeta),
      );
    } else if (isInserting) {
      context.missing(_featureMeta);
    }
    if (data.containsKey('server_result_id')) {
      context.handle(
        _serverResultIdMeta,
        serverResultId.isAcceptableOrUnknown(
          data['server_result_id']!,
          _serverResultIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_serverResultIdMeta);
    }
    if (data.containsKey('state')) {
      context.handle(
        _stateMeta,
        state.isAcceptableOrUnknown(data['state']!, _stateMeta),
      );
    } else if (isInserting) {
      context.missing(_stateMeta);
    }
    if (data.containsKey('applied_at')) {
      context.handle(
        _appliedAtMeta,
        appliedAt.isAcceptableOrUnknown(data['applied_at']!, _appliedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_appliedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {
    environmentId,
    userId,
    feature,
    serverResultId,
  };
  @override
  AppliedAiResultRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppliedAiResultRow(
      environmentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}environment_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      feature: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}feature'],
      )!,
      serverResultId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_result_id'],
      )!,
      state: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state'],
      )!,
      appliedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}applied_at'],
      )!,
    );
  }

  @override
  $AppliedAiResultsTable createAlias(String alias) {
    return $AppliedAiResultsTable(attachedDatabase, alias);
  }
}

class AppliedAiResultRow extends DataClass
    implements Insertable<AppliedAiResultRow> {
  final String environmentId;
  final String userId;
  final String feature;
  final String serverResultId;

  /// 'applied' | 'deleted'
  final String state;
  final int appliedAt;
  const AppliedAiResultRow({
    required this.environmentId,
    required this.userId,
    required this.feature,
    required this.serverResultId,
    required this.state,
    required this.appliedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['environment_id'] = Variable<String>(environmentId);
    map['user_id'] = Variable<String>(userId);
    map['feature'] = Variable<String>(feature);
    map['server_result_id'] = Variable<String>(serverResultId);
    map['state'] = Variable<String>(state);
    map['applied_at'] = Variable<int>(appliedAt);
    return map;
  }

  AppliedAiResultsCompanion toCompanion(bool nullToAbsent) {
    return AppliedAiResultsCompanion(
      environmentId: Value(environmentId),
      userId: Value(userId),
      feature: Value(feature),
      serverResultId: Value(serverResultId),
      state: Value(state),
      appliedAt: Value(appliedAt),
    );
  }

  factory AppliedAiResultRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppliedAiResultRow(
      environmentId: serializer.fromJson<String>(json['environmentId']),
      userId: serializer.fromJson<String>(json['userId']),
      feature: serializer.fromJson<String>(json['feature']),
      serverResultId: serializer.fromJson<String>(json['serverResultId']),
      state: serializer.fromJson<String>(json['state']),
      appliedAt: serializer.fromJson<int>(json['appliedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'environmentId': serializer.toJson<String>(environmentId),
      'userId': serializer.toJson<String>(userId),
      'feature': serializer.toJson<String>(feature),
      'serverResultId': serializer.toJson<String>(serverResultId),
      'state': serializer.toJson<String>(state),
      'appliedAt': serializer.toJson<int>(appliedAt),
    };
  }

  AppliedAiResultRow copyWith({
    String? environmentId,
    String? userId,
    String? feature,
    String? serverResultId,
    String? state,
    int? appliedAt,
  }) => AppliedAiResultRow(
    environmentId: environmentId ?? this.environmentId,
    userId: userId ?? this.userId,
    feature: feature ?? this.feature,
    serverResultId: serverResultId ?? this.serverResultId,
    state: state ?? this.state,
    appliedAt: appliedAt ?? this.appliedAt,
  );
  AppliedAiResultRow copyWithCompanion(AppliedAiResultsCompanion data) {
    return AppliedAiResultRow(
      environmentId: data.environmentId.present
          ? data.environmentId.value
          : this.environmentId,
      userId: data.userId.present ? data.userId.value : this.userId,
      feature: data.feature.present ? data.feature.value : this.feature,
      serverResultId: data.serverResultId.present
          ? data.serverResultId.value
          : this.serverResultId,
      state: data.state.present ? data.state.value : this.state,
      appliedAt: data.appliedAt.present ? data.appliedAt.value : this.appliedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppliedAiResultRow(')
          ..write('environmentId: $environmentId, ')
          ..write('userId: $userId, ')
          ..write('feature: $feature, ')
          ..write('serverResultId: $serverResultId, ')
          ..write('state: $state, ')
          ..write('appliedAt: $appliedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    environmentId,
    userId,
    feature,
    serverResultId,
    state,
    appliedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppliedAiResultRow &&
          other.environmentId == this.environmentId &&
          other.userId == this.userId &&
          other.feature == this.feature &&
          other.serverResultId == this.serverResultId &&
          other.state == this.state &&
          other.appliedAt == this.appliedAt);
}

class AppliedAiResultsCompanion extends UpdateCompanion<AppliedAiResultRow> {
  final Value<String> environmentId;
  final Value<String> userId;
  final Value<String> feature;
  final Value<String> serverResultId;
  final Value<String> state;
  final Value<int> appliedAt;
  final Value<int> rowid;
  const AppliedAiResultsCompanion({
    this.environmentId = const Value.absent(),
    this.userId = const Value.absent(),
    this.feature = const Value.absent(),
    this.serverResultId = const Value.absent(),
    this.state = const Value.absent(),
    this.appliedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AppliedAiResultsCompanion.insert({
    required String environmentId,
    required String userId,
    required String feature,
    required String serverResultId,
    required String state,
    required int appliedAt,
    this.rowid = const Value.absent(),
  }) : environmentId = Value(environmentId),
       userId = Value(userId),
       feature = Value(feature),
       serverResultId = Value(serverResultId),
       state = Value(state),
       appliedAt = Value(appliedAt);
  static Insertable<AppliedAiResultRow> custom({
    Expression<String>? environmentId,
    Expression<String>? userId,
    Expression<String>? feature,
    Expression<String>? serverResultId,
    Expression<String>? state,
    Expression<int>? appliedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (environmentId != null) 'environment_id': environmentId,
      if (userId != null) 'user_id': userId,
      if (feature != null) 'feature': feature,
      if (serverResultId != null) 'server_result_id': serverResultId,
      if (state != null) 'state': state,
      if (appliedAt != null) 'applied_at': appliedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AppliedAiResultsCompanion copyWith({
    Value<String>? environmentId,
    Value<String>? userId,
    Value<String>? feature,
    Value<String>? serverResultId,
    Value<String>? state,
    Value<int>? appliedAt,
    Value<int>? rowid,
  }) {
    return AppliedAiResultsCompanion(
      environmentId: environmentId ?? this.environmentId,
      userId: userId ?? this.userId,
      feature: feature ?? this.feature,
      serverResultId: serverResultId ?? this.serverResultId,
      state: state ?? this.state,
      appliedAt: appliedAt ?? this.appliedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (environmentId.present) {
      map['environment_id'] = Variable<String>(environmentId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (feature.present) {
      map['feature'] = Variable<String>(feature.value);
    }
    if (serverResultId.present) {
      map['server_result_id'] = Variable<String>(serverResultId.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (appliedAt.present) {
      map['applied_at'] = Variable<int>(appliedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppliedAiResultsCompanion(')
          ..write('environmentId: $environmentId, ')
          ..write('userId: $userId, ')
          ..write('feature: $feature, ')
          ..write('serverResultId: $serverResultId, ')
          ..write('state: $state, ')
          ..write('appliedAt: $appliedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $StudyLibraryMetaTable extends StudyLibraryMeta
    with TableInfo<$StudyLibraryMetaTable, StudyLibraryMetaRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StudyLibraryMetaTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _environmentIdMeta = const VerificationMeta(
    'environmentId',
  );
  @override
  late final GeneratedColumn<String> environmentId = GeneratedColumn<String>(
    'environment_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    environmentId,
    userId,
    revision,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'study_library_meta';
  @override
  VerificationContext validateIntegrity(
    Insertable<StudyLibraryMetaRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('environment_id')) {
      context.handle(
        _environmentIdMeta,
        environmentId.isAcceptableOrUnknown(
          data['environment_id']!,
          _environmentIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_environmentIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    } else if (isInserting) {
      context.missing(_revisionMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {environmentId, userId};
  @override
  StudyLibraryMetaRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StudyLibraryMetaRow(
      environmentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}environment_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $StudyLibraryMetaTable createAlias(String alias) {
    return $StudyLibraryMetaTable(attachedDatabase, alias);
  }
}

class StudyLibraryMetaRow extends DataClass
    implements Insertable<StudyLibraryMetaRow> {
  final String environmentId;
  final String userId;
  final int revision;
  final int updatedAt;
  const StudyLibraryMetaRow({
    required this.environmentId,
    required this.userId,
    required this.revision,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['environment_id'] = Variable<String>(environmentId);
    map['user_id'] = Variable<String>(userId);
    map['revision'] = Variable<int>(revision);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  StudyLibraryMetaCompanion toCompanion(bool nullToAbsent) {
    return StudyLibraryMetaCompanion(
      environmentId: Value(environmentId),
      userId: Value(userId),
      revision: Value(revision),
      updatedAt: Value(updatedAt),
    );
  }

  factory StudyLibraryMetaRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StudyLibraryMetaRow(
      environmentId: serializer.fromJson<String>(json['environmentId']),
      userId: serializer.fromJson<String>(json['userId']),
      revision: serializer.fromJson<int>(json['revision']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'environmentId': serializer.toJson<String>(environmentId),
      'userId': serializer.toJson<String>(userId),
      'revision': serializer.toJson<int>(revision),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  StudyLibraryMetaRow copyWith({
    String? environmentId,
    String? userId,
    int? revision,
    int? updatedAt,
  }) => StudyLibraryMetaRow(
    environmentId: environmentId ?? this.environmentId,
    userId: userId ?? this.userId,
    revision: revision ?? this.revision,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  StudyLibraryMetaRow copyWithCompanion(StudyLibraryMetaCompanion data) {
    return StudyLibraryMetaRow(
      environmentId: data.environmentId.present
          ? data.environmentId.value
          : this.environmentId,
      userId: data.userId.present ? data.userId.value : this.userId,
      revision: data.revision.present ? data.revision.value : this.revision,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StudyLibraryMetaRow(')
          ..write('environmentId: $environmentId, ')
          ..write('userId: $userId, ')
          ..write('revision: $revision, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(environmentId, userId, revision, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StudyLibraryMetaRow &&
          other.environmentId == this.environmentId &&
          other.userId == this.userId &&
          other.revision == this.revision &&
          other.updatedAt == this.updatedAt);
}

class StudyLibraryMetaCompanion extends UpdateCompanion<StudyLibraryMetaRow> {
  final Value<String> environmentId;
  final Value<String> userId;
  final Value<int> revision;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const StudyLibraryMetaCompanion({
    this.environmentId = const Value.absent(),
    this.userId = const Value.absent(),
    this.revision = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StudyLibraryMetaCompanion.insert({
    required String environmentId,
    required String userId,
    required int revision,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : environmentId = Value(environmentId),
       userId = Value(userId),
       revision = Value(revision),
       updatedAt = Value(updatedAt);
  static Insertable<StudyLibraryMetaRow> custom({
    Expression<String>? environmentId,
    Expression<String>? userId,
    Expression<int>? revision,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (environmentId != null) 'environment_id': environmentId,
      if (userId != null) 'user_id': userId,
      if (revision != null) 'revision': revision,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StudyLibraryMetaCompanion copyWith({
    Value<String>? environmentId,
    Value<String>? userId,
    Value<int>? revision,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return StudyLibraryMetaCompanion(
      environmentId: environmentId ?? this.environmentId,
      userId: userId ?? this.userId,
      revision: revision ?? this.revision,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (environmentId.present) {
      map['environment_id'] = Variable<String>(environmentId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StudyLibraryMetaCompanion(')
          ..write('environmentId: $environmentId, ')
          ..write('userId: $userId, ')
          ..write('revision: $revision, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $StudyDownloadsTable extends StudyDownloads
    with TableInfo<$StudyDownloadsTable, StudyDownloadRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StudyDownloadsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _environmentIdMeta = const VerificationMeta(
    'environmentId',
  );
  @override
  late final GeneratedColumn<String> environmentId = GeneratedColumn<String>(
    'environment_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _subjectIdMeta = const VerificationMeta(
    'subjectId',
  );
  @override
  late final GeneratedColumn<String> subjectId = GeneratedColumn<String>(
    'subject_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _releaseIdMeta = const VerificationMeta(
    'releaseId',
  );
  @override
  late final GeneratedColumn<String> releaseId = GeneratedColumn<String>(
    'release_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _assetIdMeta = const VerificationMeta(
    'assetId',
  );
  @override
  late final GeneratedColumn<String> assetId = GeneratedColumn<String>(
    'asset_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mimeMeta = const VerificationMeta('mime');
  @override
  late final GeneratedColumn<String> mime = GeneratedColumn<String>(
    'mime',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sha256Meta = const VerificationMeta('sha256');
  @override
  late final GeneratedColumn<String> sha256 = GeneratedColumn<String>(
    'sha256',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bytesMeta = const VerificationMeta('bytes');
  @override
  late final GeneratedColumn<int> bytes = GeneratedColumn<int>(
    'bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pathMeta = const VerificationMeta('path');
  @override
  late final GeneratedColumn<String> path = GeneratedColumn<String>(
    'path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _downloadedAtMeta = const VerificationMeta(
    'downloadedAt',
  );
  @override
  late final GeneratedColumn<int> downloadedAt = GeneratedColumn<int>(
    'downloaded_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    environmentId,
    userId,
    subjectId,
    releaseId,
    assetId,
    kind,
    mime,
    sha256,
    bytes,
    path,
    downloadedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'study_downloads';
  @override
  VerificationContext validateIntegrity(
    Insertable<StudyDownloadRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('environment_id')) {
      context.handle(
        _environmentIdMeta,
        environmentId.isAcceptableOrUnknown(
          data['environment_id']!,
          _environmentIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_environmentIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('subject_id')) {
      context.handle(
        _subjectIdMeta,
        subjectId.isAcceptableOrUnknown(data['subject_id']!, _subjectIdMeta),
      );
    } else if (isInserting) {
      context.missing(_subjectIdMeta);
    }
    if (data.containsKey('release_id')) {
      context.handle(
        _releaseIdMeta,
        releaseId.isAcceptableOrUnknown(data['release_id']!, _releaseIdMeta),
      );
    } else if (isInserting) {
      context.missing(_releaseIdMeta);
    }
    if (data.containsKey('asset_id')) {
      context.handle(
        _assetIdMeta,
        assetId.isAcceptableOrUnknown(data['asset_id']!, _assetIdMeta),
      );
    } else if (isInserting) {
      context.missing(_assetIdMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('mime')) {
      context.handle(
        _mimeMeta,
        mime.isAcceptableOrUnknown(data['mime']!, _mimeMeta),
      );
    } else if (isInserting) {
      context.missing(_mimeMeta);
    }
    if (data.containsKey('sha256')) {
      context.handle(
        _sha256Meta,
        sha256.isAcceptableOrUnknown(data['sha256']!, _sha256Meta),
      );
    } else if (isInserting) {
      context.missing(_sha256Meta);
    }
    if (data.containsKey('bytes')) {
      context.handle(
        _bytesMeta,
        bytes.isAcceptableOrUnknown(data['bytes']!, _bytesMeta),
      );
    } else if (isInserting) {
      context.missing(_bytesMeta);
    }
    if (data.containsKey('path')) {
      context.handle(
        _pathMeta,
        path.isAcceptableOrUnknown(data['path']!, _pathMeta),
      );
    } else if (isInserting) {
      context.missing(_pathMeta);
    }
    if (data.containsKey('downloaded_at')) {
      context.handle(
        _downloadedAtMeta,
        downloadedAt.isAcceptableOrUnknown(
          data['downloaded_at']!,
          _downloadedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_downloadedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {
    environmentId,
    userId,
    subjectId,
    releaseId,
    assetId,
  };
  @override
  StudyDownloadRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StudyDownloadRow(
      environmentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}environment_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      subjectId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subject_id'],
      )!,
      releaseId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}release_id'],
      )!,
      assetId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}asset_id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      mime: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mime'],
      )!,
      sha256: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sha256'],
      )!,
      bytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}bytes'],
      )!,
      path: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}path'],
      )!,
      downloadedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}downloaded_at'],
      )!,
    );
  }

  @override
  $StudyDownloadsTable createAlias(String alias) {
    return $StudyDownloadsTable(attachedDatabase, alias);
  }
}

class StudyDownloadRow extends DataClass
    implements Insertable<StudyDownloadRow> {
  final String environmentId;
  final String userId;
  final String subjectId;
  final String releaseId;
  final String assetId;
  final String kind;
  final String mime;
  final String sha256;
  final int bytes;
  final String path;
  final int downloadedAt;
  const StudyDownloadRow({
    required this.environmentId,
    required this.userId,
    required this.subjectId,
    required this.releaseId,
    required this.assetId,
    required this.kind,
    required this.mime,
    required this.sha256,
    required this.bytes,
    required this.path,
    required this.downloadedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['environment_id'] = Variable<String>(environmentId);
    map['user_id'] = Variable<String>(userId);
    map['subject_id'] = Variable<String>(subjectId);
    map['release_id'] = Variable<String>(releaseId);
    map['asset_id'] = Variable<String>(assetId);
    map['kind'] = Variable<String>(kind);
    map['mime'] = Variable<String>(mime);
    map['sha256'] = Variable<String>(sha256);
    map['bytes'] = Variable<int>(bytes);
    map['path'] = Variable<String>(path);
    map['downloaded_at'] = Variable<int>(downloadedAt);
    return map;
  }

  StudyDownloadsCompanion toCompanion(bool nullToAbsent) {
    return StudyDownloadsCompanion(
      environmentId: Value(environmentId),
      userId: Value(userId),
      subjectId: Value(subjectId),
      releaseId: Value(releaseId),
      assetId: Value(assetId),
      kind: Value(kind),
      mime: Value(mime),
      sha256: Value(sha256),
      bytes: Value(bytes),
      path: Value(path),
      downloadedAt: Value(downloadedAt),
    );
  }

  factory StudyDownloadRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StudyDownloadRow(
      environmentId: serializer.fromJson<String>(json['environmentId']),
      userId: serializer.fromJson<String>(json['userId']),
      subjectId: serializer.fromJson<String>(json['subjectId']),
      releaseId: serializer.fromJson<String>(json['releaseId']),
      assetId: serializer.fromJson<String>(json['assetId']),
      kind: serializer.fromJson<String>(json['kind']),
      mime: serializer.fromJson<String>(json['mime']),
      sha256: serializer.fromJson<String>(json['sha256']),
      bytes: serializer.fromJson<int>(json['bytes']),
      path: serializer.fromJson<String>(json['path']),
      downloadedAt: serializer.fromJson<int>(json['downloadedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'environmentId': serializer.toJson<String>(environmentId),
      'userId': serializer.toJson<String>(userId),
      'subjectId': serializer.toJson<String>(subjectId),
      'releaseId': serializer.toJson<String>(releaseId),
      'assetId': serializer.toJson<String>(assetId),
      'kind': serializer.toJson<String>(kind),
      'mime': serializer.toJson<String>(mime),
      'sha256': serializer.toJson<String>(sha256),
      'bytes': serializer.toJson<int>(bytes),
      'path': serializer.toJson<String>(path),
      'downloadedAt': serializer.toJson<int>(downloadedAt),
    };
  }

  StudyDownloadRow copyWith({
    String? environmentId,
    String? userId,
    String? subjectId,
    String? releaseId,
    String? assetId,
    String? kind,
    String? mime,
    String? sha256,
    int? bytes,
    String? path,
    int? downloadedAt,
  }) => StudyDownloadRow(
    environmentId: environmentId ?? this.environmentId,
    userId: userId ?? this.userId,
    subjectId: subjectId ?? this.subjectId,
    releaseId: releaseId ?? this.releaseId,
    assetId: assetId ?? this.assetId,
    kind: kind ?? this.kind,
    mime: mime ?? this.mime,
    sha256: sha256 ?? this.sha256,
    bytes: bytes ?? this.bytes,
    path: path ?? this.path,
    downloadedAt: downloadedAt ?? this.downloadedAt,
  );
  StudyDownloadRow copyWithCompanion(StudyDownloadsCompanion data) {
    return StudyDownloadRow(
      environmentId: data.environmentId.present
          ? data.environmentId.value
          : this.environmentId,
      userId: data.userId.present ? data.userId.value : this.userId,
      subjectId: data.subjectId.present ? data.subjectId.value : this.subjectId,
      releaseId: data.releaseId.present ? data.releaseId.value : this.releaseId,
      assetId: data.assetId.present ? data.assetId.value : this.assetId,
      kind: data.kind.present ? data.kind.value : this.kind,
      mime: data.mime.present ? data.mime.value : this.mime,
      sha256: data.sha256.present ? data.sha256.value : this.sha256,
      bytes: data.bytes.present ? data.bytes.value : this.bytes,
      path: data.path.present ? data.path.value : this.path,
      downloadedAt: data.downloadedAt.present
          ? data.downloadedAt.value
          : this.downloadedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StudyDownloadRow(')
          ..write('environmentId: $environmentId, ')
          ..write('userId: $userId, ')
          ..write('subjectId: $subjectId, ')
          ..write('releaseId: $releaseId, ')
          ..write('assetId: $assetId, ')
          ..write('kind: $kind, ')
          ..write('mime: $mime, ')
          ..write('sha256: $sha256, ')
          ..write('bytes: $bytes, ')
          ..write('path: $path, ')
          ..write('downloadedAt: $downloadedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    environmentId,
    userId,
    subjectId,
    releaseId,
    assetId,
    kind,
    mime,
    sha256,
    bytes,
    path,
    downloadedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StudyDownloadRow &&
          other.environmentId == this.environmentId &&
          other.userId == this.userId &&
          other.subjectId == this.subjectId &&
          other.releaseId == this.releaseId &&
          other.assetId == this.assetId &&
          other.kind == this.kind &&
          other.mime == this.mime &&
          other.sha256 == this.sha256 &&
          other.bytes == this.bytes &&
          other.path == this.path &&
          other.downloadedAt == this.downloadedAt);
}

class StudyDownloadsCompanion extends UpdateCompanion<StudyDownloadRow> {
  final Value<String> environmentId;
  final Value<String> userId;
  final Value<String> subjectId;
  final Value<String> releaseId;
  final Value<String> assetId;
  final Value<String> kind;
  final Value<String> mime;
  final Value<String> sha256;
  final Value<int> bytes;
  final Value<String> path;
  final Value<int> downloadedAt;
  final Value<int> rowid;
  const StudyDownloadsCompanion({
    this.environmentId = const Value.absent(),
    this.userId = const Value.absent(),
    this.subjectId = const Value.absent(),
    this.releaseId = const Value.absent(),
    this.assetId = const Value.absent(),
    this.kind = const Value.absent(),
    this.mime = const Value.absent(),
    this.sha256 = const Value.absent(),
    this.bytes = const Value.absent(),
    this.path = const Value.absent(),
    this.downloadedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StudyDownloadsCompanion.insert({
    required String environmentId,
    required String userId,
    required String subjectId,
    required String releaseId,
    required String assetId,
    required String kind,
    required String mime,
    required String sha256,
    required int bytes,
    required String path,
    required int downloadedAt,
    this.rowid = const Value.absent(),
  }) : environmentId = Value(environmentId),
       userId = Value(userId),
       subjectId = Value(subjectId),
       releaseId = Value(releaseId),
       assetId = Value(assetId),
       kind = Value(kind),
       mime = Value(mime),
       sha256 = Value(sha256),
       bytes = Value(bytes),
       path = Value(path),
       downloadedAt = Value(downloadedAt);
  static Insertable<StudyDownloadRow> custom({
    Expression<String>? environmentId,
    Expression<String>? userId,
    Expression<String>? subjectId,
    Expression<String>? releaseId,
    Expression<String>? assetId,
    Expression<String>? kind,
    Expression<String>? mime,
    Expression<String>? sha256,
    Expression<int>? bytes,
    Expression<String>? path,
    Expression<int>? downloadedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (environmentId != null) 'environment_id': environmentId,
      if (userId != null) 'user_id': userId,
      if (subjectId != null) 'subject_id': subjectId,
      if (releaseId != null) 'release_id': releaseId,
      if (assetId != null) 'asset_id': assetId,
      if (kind != null) 'kind': kind,
      if (mime != null) 'mime': mime,
      if (sha256 != null) 'sha256': sha256,
      if (bytes != null) 'bytes': bytes,
      if (path != null) 'path': path,
      if (downloadedAt != null) 'downloaded_at': downloadedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StudyDownloadsCompanion copyWith({
    Value<String>? environmentId,
    Value<String>? userId,
    Value<String>? subjectId,
    Value<String>? releaseId,
    Value<String>? assetId,
    Value<String>? kind,
    Value<String>? mime,
    Value<String>? sha256,
    Value<int>? bytes,
    Value<String>? path,
    Value<int>? downloadedAt,
    Value<int>? rowid,
  }) {
    return StudyDownloadsCompanion(
      environmentId: environmentId ?? this.environmentId,
      userId: userId ?? this.userId,
      subjectId: subjectId ?? this.subjectId,
      releaseId: releaseId ?? this.releaseId,
      assetId: assetId ?? this.assetId,
      kind: kind ?? this.kind,
      mime: mime ?? this.mime,
      sha256: sha256 ?? this.sha256,
      bytes: bytes ?? this.bytes,
      path: path ?? this.path,
      downloadedAt: downloadedAt ?? this.downloadedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (environmentId.present) {
      map['environment_id'] = Variable<String>(environmentId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (subjectId.present) {
      map['subject_id'] = Variable<String>(subjectId.value);
    }
    if (releaseId.present) {
      map['release_id'] = Variable<String>(releaseId.value);
    }
    if (assetId.present) {
      map['asset_id'] = Variable<String>(assetId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (mime.present) {
      map['mime'] = Variable<String>(mime.value);
    }
    if (sha256.present) {
      map['sha256'] = Variable<String>(sha256.value);
    }
    if (bytes.present) {
      map['bytes'] = Variable<int>(bytes.value);
    }
    if (path.present) {
      map['path'] = Variable<String>(path.value);
    }
    if (downloadedAt.present) {
      map['downloaded_at'] = Variable<int>(downloadedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StudyDownloadsCompanion(')
          ..write('environmentId: $environmentId, ')
          ..write('userId: $userId, ')
          ..write('subjectId: $subjectId, ')
          ..write('releaseId: $releaseId, ')
          ..write('assetId: $assetId, ')
          ..write('kind: $kind, ')
          ..write('mime: $mime, ')
          ..write('sha256: $sha256, ')
          ..write('bytes: $bytes, ')
          ..write('path: $path, ')
          ..write('downloadedAt: $downloadedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $StudyFiguresTable extends StudyFigures
    with TableInfo<$StudyFiguresTable, StudyFigureRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StudyFiguresTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _environmentIdMeta = const VerificationMeta(
    'environmentId',
  );
  @override
  late final GeneratedColumn<String> environmentId = GeneratedColumn<String>(
    'environment_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _subjectIdMeta = const VerificationMeta(
    'subjectId',
  );
  @override
  late final GeneratedColumn<String> subjectId = GeneratedColumn<String>(
    'subject_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _figureKeyMeta = const VerificationMeta(
    'figureKey',
  );
  @override
  late final GeneratedColumn<String> figureKey = GeneratedColumn<String>(
    'figure_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _formatMeta = const VerificationMeta('format');
  @override
  late final GeneratedColumn<String> format = GeneratedColumn<String>(
    'format',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contentMeta = const VerificationMeta(
    'content',
  );
  @override
  late final GeneratedColumn<String> content = GeneratedColumn<String>(
    'content',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _altTextMeta = const VerificationMeta(
    'altText',
  );
  @override
  late final GeneratedColumn<String> altText = GeneratedColumn<String>(
    'alt_text',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _captionMeta = const VerificationMeta(
    'caption',
  );
  @override
  late final GeneratedColumn<String> caption = GeneratedColumn<String>(
    'caption',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _displayMeta = const VerificationMeta(
    'display',
  );
  @override
  late final GeneratedColumn<String> display = GeneratedColumn<String>(
    'display',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contentVersionMeta = const VerificationMeta(
    'contentVersion',
  );
  @override
  late final GeneratedColumn<int> contentVersion = GeneratedColumn<int>(
    'content_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _checksumMeta = const VerificationMeta(
    'checksum',
  );
  @override
  late final GeneratedColumn<String> checksum = GeneratedColumn<String>(
    'checksum',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _targetsJsonMeta = const VerificationMeta(
    'targetsJson',
  );
  @override
  late final GeneratedColumn<String> targetsJson = GeneratedColumn<String>(
    'targets_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    environmentId,
    userId,
    subjectId,
    figureKey,
    format,
    content,
    title,
    altText,
    caption,
    display,
    contentVersion,
    checksum,
    targetsJson,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'study_figures';
  @override
  VerificationContext validateIntegrity(
    Insertable<StudyFigureRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('environment_id')) {
      context.handle(
        _environmentIdMeta,
        environmentId.isAcceptableOrUnknown(
          data['environment_id']!,
          _environmentIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_environmentIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('subject_id')) {
      context.handle(
        _subjectIdMeta,
        subjectId.isAcceptableOrUnknown(data['subject_id']!, _subjectIdMeta),
      );
    } else if (isInserting) {
      context.missing(_subjectIdMeta);
    }
    if (data.containsKey('figure_key')) {
      context.handle(
        _figureKeyMeta,
        figureKey.isAcceptableOrUnknown(data['figure_key']!, _figureKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_figureKeyMeta);
    }
    if (data.containsKey('format')) {
      context.handle(
        _formatMeta,
        format.isAcceptableOrUnknown(data['format']!, _formatMeta),
      );
    } else if (isInserting) {
      context.missing(_formatMeta);
    }
    if (data.containsKey('content')) {
      context.handle(
        _contentMeta,
        content.isAcceptableOrUnknown(data['content']!, _contentMeta),
      );
    } else if (isInserting) {
      context.missing(_contentMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    }
    if (data.containsKey('alt_text')) {
      context.handle(
        _altTextMeta,
        altText.isAcceptableOrUnknown(data['alt_text']!, _altTextMeta),
      );
    }
    if (data.containsKey('caption')) {
      context.handle(
        _captionMeta,
        caption.isAcceptableOrUnknown(data['caption']!, _captionMeta),
      );
    }
    if (data.containsKey('display')) {
      context.handle(
        _displayMeta,
        display.isAcceptableOrUnknown(data['display']!, _displayMeta),
      );
    } else if (isInserting) {
      context.missing(_displayMeta);
    }
    if (data.containsKey('content_version')) {
      context.handle(
        _contentVersionMeta,
        contentVersion.isAcceptableOrUnknown(
          data['content_version']!,
          _contentVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_contentVersionMeta);
    }
    if (data.containsKey('checksum')) {
      context.handle(
        _checksumMeta,
        checksum.isAcceptableOrUnknown(data['checksum']!, _checksumMeta),
      );
    }
    if (data.containsKey('targets_json')) {
      context.handle(
        _targetsJsonMeta,
        targetsJson.isAcceptableOrUnknown(
          data['targets_json']!,
          _targetsJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_targetsJsonMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {
    environmentId,
    userId,
    subjectId,
    figureKey,
  };
  @override
  StudyFigureRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StudyFigureRow(
      environmentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}environment_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      subjectId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subject_id'],
      )!,
      figureKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}figure_key'],
      )!,
      format: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}format'],
      )!,
      content: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      ),
      altText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}alt_text'],
      ),
      caption: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}caption'],
      ),
      display: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display'],
      )!,
      contentVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}content_version'],
      )!,
      checksum: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}checksum'],
      ),
      targetsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}targets_json'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $StudyFiguresTable createAlias(String alias) {
    return $StudyFiguresTable(attachedDatabase, alias);
  }
}

class StudyFigureRow extends DataClass implements Insertable<StudyFigureRow> {
  final String environmentId;
  final String userId;
  final String subjectId;
  final String figureKey;
  final String format;
  final String content;
  final String? title;
  final String? altText;
  final String? caption;
  final String display;
  final int contentVersion;
  final String? checksum;
  final String targetsJson;
  final int updatedAt;
  const StudyFigureRow({
    required this.environmentId,
    required this.userId,
    required this.subjectId,
    required this.figureKey,
    required this.format,
    required this.content,
    this.title,
    this.altText,
    this.caption,
    required this.display,
    required this.contentVersion,
    this.checksum,
    required this.targetsJson,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['environment_id'] = Variable<String>(environmentId);
    map['user_id'] = Variable<String>(userId);
    map['subject_id'] = Variable<String>(subjectId);
    map['figure_key'] = Variable<String>(figureKey);
    map['format'] = Variable<String>(format);
    map['content'] = Variable<String>(content);
    if (!nullToAbsent || title != null) {
      map['title'] = Variable<String>(title);
    }
    if (!nullToAbsent || altText != null) {
      map['alt_text'] = Variable<String>(altText);
    }
    if (!nullToAbsent || caption != null) {
      map['caption'] = Variable<String>(caption);
    }
    map['display'] = Variable<String>(display);
    map['content_version'] = Variable<int>(contentVersion);
    if (!nullToAbsent || checksum != null) {
      map['checksum'] = Variable<String>(checksum);
    }
    map['targets_json'] = Variable<String>(targetsJson);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  StudyFiguresCompanion toCompanion(bool nullToAbsent) {
    return StudyFiguresCompanion(
      environmentId: Value(environmentId),
      userId: Value(userId),
      subjectId: Value(subjectId),
      figureKey: Value(figureKey),
      format: Value(format),
      content: Value(content),
      title: title == null && nullToAbsent
          ? const Value.absent()
          : Value(title),
      altText: altText == null && nullToAbsent
          ? const Value.absent()
          : Value(altText),
      caption: caption == null && nullToAbsent
          ? const Value.absent()
          : Value(caption),
      display: Value(display),
      contentVersion: Value(contentVersion),
      checksum: checksum == null && nullToAbsent
          ? const Value.absent()
          : Value(checksum),
      targetsJson: Value(targetsJson),
      updatedAt: Value(updatedAt),
    );
  }

  factory StudyFigureRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StudyFigureRow(
      environmentId: serializer.fromJson<String>(json['environmentId']),
      userId: serializer.fromJson<String>(json['userId']),
      subjectId: serializer.fromJson<String>(json['subjectId']),
      figureKey: serializer.fromJson<String>(json['figureKey']),
      format: serializer.fromJson<String>(json['format']),
      content: serializer.fromJson<String>(json['content']),
      title: serializer.fromJson<String?>(json['title']),
      altText: serializer.fromJson<String?>(json['altText']),
      caption: serializer.fromJson<String?>(json['caption']),
      display: serializer.fromJson<String>(json['display']),
      contentVersion: serializer.fromJson<int>(json['contentVersion']),
      checksum: serializer.fromJson<String?>(json['checksum']),
      targetsJson: serializer.fromJson<String>(json['targetsJson']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'environmentId': serializer.toJson<String>(environmentId),
      'userId': serializer.toJson<String>(userId),
      'subjectId': serializer.toJson<String>(subjectId),
      'figureKey': serializer.toJson<String>(figureKey),
      'format': serializer.toJson<String>(format),
      'content': serializer.toJson<String>(content),
      'title': serializer.toJson<String?>(title),
      'altText': serializer.toJson<String?>(altText),
      'caption': serializer.toJson<String?>(caption),
      'display': serializer.toJson<String>(display),
      'contentVersion': serializer.toJson<int>(contentVersion),
      'checksum': serializer.toJson<String?>(checksum),
      'targetsJson': serializer.toJson<String>(targetsJson),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  StudyFigureRow copyWith({
    String? environmentId,
    String? userId,
    String? subjectId,
    String? figureKey,
    String? format,
    String? content,
    Value<String?> title = const Value.absent(),
    Value<String?> altText = const Value.absent(),
    Value<String?> caption = const Value.absent(),
    String? display,
    int? contentVersion,
    Value<String?> checksum = const Value.absent(),
    String? targetsJson,
    int? updatedAt,
  }) => StudyFigureRow(
    environmentId: environmentId ?? this.environmentId,
    userId: userId ?? this.userId,
    subjectId: subjectId ?? this.subjectId,
    figureKey: figureKey ?? this.figureKey,
    format: format ?? this.format,
    content: content ?? this.content,
    title: title.present ? title.value : this.title,
    altText: altText.present ? altText.value : this.altText,
    caption: caption.present ? caption.value : this.caption,
    display: display ?? this.display,
    contentVersion: contentVersion ?? this.contentVersion,
    checksum: checksum.present ? checksum.value : this.checksum,
    targetsJson: targetsJson ?? this.targetsJson,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  StudyFigureRow copyWithCompanion(StudyFiguresCompanion data) {
    return StudyFigureRow(
      environmentId: data.environmentId.present
          ? data.environmentId.value
          : this.environmentId,
      userId: data.userId.present ? data.userId.value : this.userId,
      subjectId: data.subjectId.present ? data.subjectId.value : this.subjectId,
      figureKey: data.figureKey.present ? data.figureKey.value : this.figureKey,
      format: data.format.present ? data.format.value : this.format,
      content: data.content.present ? data.content.value : this.content,
      title: data.title.present ? data.title.value : this.title,
      altText: data.altText.present ? data.altText.value : this.altText,
      caption: data.caption.present ? data.caption.value : this.caption,
      display: data.display.present ? data.display.value : this.display,
      contentVersion: data.contentVersion.present
          ? data.contentVersion.value
          : this.contentVersion,
      checksum: data.checksum.present ? data.checksum.value : this.checksum,
      targetsJson: data.targetsJson.present
          ? data.targetsJson.value
          : this.targetsJson,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StudyFigureRow(')
          ..write('environmentId: $environmentId, ')
          ..write('userId: $userId, ')
          ..write('subjectId: $subjectId, ')
          ..write('figureKey: $figureKey, ')
          ..write('format: $format, ')
          ..write('content: $content, ')
          ..write('title: $title, ')
          ..write('altText: $altText, ')
          ..write('caption: $caption, ')
          ..write('display: $display, ')
          ..write('contentVersion: $contentVersion, ')
          ..write('checksum: $checksum, ')
          ..write('targetsJson: $targetsJson, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    environmentId,
    userId,
    subjectId,
    figureKey,
    format,
    content,
    title,
    altText,
    caption,
    display,
    contentVersion,
    checksum,
    targetsJson,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StudyFigureRow &&
          other.environmentId == this.environmentId &&
          other.userId == this.userId &&
          other.subjectId == this.subjectId &&
          other.figureKey == this.figureKey &&
          other.format == this.format &&
          other.content == this.content &&
          other.title == this.title &&
          other.altText == this.altText &&
          other.caption == this.caption &&
          other.display == this.display &&
          other.contentVersion == this.contentVersion &&
          other.checksum == this.checksum &&
          other.targetsJson == this.targetsJson &&
          other.updatedAt == this.updatedAt);
}

class StudyFiguresCompanion extends UpdateCompanion<StudyFigureRow> {
  final Value<String> environmentId;
  final Value<String> userId;
  final Value<String> subjectId;
  final Value<String> figureKey;
  final Value<String> format;
  final Value<String> content;
  final Value<String?> title;
  final Value<String?> altText;
  final Value<String?> caption;
  final Value<String> display;
  final Value<int> contentVersion;
  final Value<String?> checksum;
  final Value<String> targetsJson;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const StudyFiguresCompanion({
    this.environmentId = const Value.absent(),
    this.userId = const Value.absent(),
    this.subjectId = const Value.absent(),
    this.figureKey = const Value.absent(),
    this.format = const Value.absent(),
    this.content = const Value.absent(),
    this.title = const Value.absent(),
    this.altText = const Value.absent(),
    this.caption = const Value.absent(),
    this.display = const Value.absent(),
    this.contentVersion = const Value.absent(),
    this.checksum = const Value.absent(),
    this.targetsJson = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StudyFiguresCompanion.insert({
    required String environmentId,
    required String userId,
    required String subjectId,
    required String figureKey,
    required String format,
    required String content,
    this.title = const Value.absent(),
    this.altText = const Value.absent(),
    this.caption = const Value.absent(),
    required String display,
    required int contentVersion,
    this.checksum = const Value.absent(),
    required String targetsJson,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : environmentId = Value(environmentId),
       userId = Value(userId),
       subjectId = Value(subjectId),
       figureKey = Value(figureKey),
       format = Value(format),
       content = Value(content),
       display = Value(display),
       contentVersion = Value(contentVersion),
       targetsJson = Value(targetsJson),
       updatedAt = Value(updatedAt);
  static Insertable<StudyFigureRow> custom({
    Expression<String>? environmentId,
    Expression<String>? userId,
    Expression<String>? subjectId,
    Expression<String>? figureKey,
    Expression<String>? format,
    Expression<String>? content,
    Expression<String>? title,
    Expression<String>? altText,
    Expression<String>? caption,
    Expression<String>? display,
    Expression<int>? contentVersion,
    Expression<String>? checksum,
    Expression<String>? targetsJson,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (environmentId != null) 'environment_id': environmentId,
      if (userId != null) 'user_id': userId,
      if (subjectId != null) 'subject_id': subjectId,
      if (figureKey != null) 'figure_key': figureKey,
      if (format != null) 'format': format,
      if (content != null) 'content': content,
      if (title != null) 'title': title,
      if (altText != null) 'alt_text': altText,
      if (caption != null) 'caption': caption,
      if (display != null) 'display': display,
      if (contentVersion != null) 'content_version': contentVersion,
      if (checksum != null) 'checksum': checksum,
      if (targetsJson != null) 'targets_json': targetsJson,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StudyFiguresCompanion copyWith({
    Value<String>? environmentId,
    Value<String>? userId,
    Value<String>? subjectId,
    Value<String>? figureKey,
    Value<String>? format,
    Value<String>? content,
    Value<String?>? title,
    Value<String?>? altText,
    Value<String?>? caption,
    Value<String>? display,
    Value<int>? contentVersion,
    Value<String?>? checksum,
    Value<String>? targetsJson,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return StudyFiguresCompanion(
      environmentId: environmentId ?? this.environmentId,
      userId: userId ?? this.userId,
      subjectId: subjectId ?? this.subjectId,
      figureKey: figureKey ?? this.figureKey,
      format: format ?? this.format,
      content: content ?? this.content,
      title: title ?? this.title,
      altText: altText ?? this.altText,
      caption: caption ?? this.caption,
      display: display ?? this.display,
      contentVersion: contentVersion ?? this.contentVersion,
      checksum: checksum ?? this.checksum,
      targetsJson: targetsJson ?? this.targetsJson,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (environmentId.present) {
      map['environment_id'] = Variable<String>(environmentId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (subjectId.present) {
      map['subject_id'] = Variable<String>(subjectId.value);
    }
    if (figureKey.present) {
      map['figure_key'] = Variable<String>(figureKey.value);
    }
    if (format.present) {
      map['format'] = Variable<String>(format.value);
    }
    if (content.present) {
      map['content'] = Variable<String>(content.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (altText.present) {
      map['alt_text'] = Variable<String>(altText.value);
    }
    if (caption.present) {
      map['caption'] = Variable<String>(caption.value);
    }
    if (display.present) {
      map['display'] = Variable<String>(display.value);
    }
    if (contentVersion.present) {
      map['content_version'] = Variable<int>(contentVersion.value);
    }
    if (checksum.present) {
      map['checksum'] = Variable<String>(checksum.value);
    }
    if (targetsJson.present) {
      map['targets_json'] = Variable<String>(targetsJson.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StudyFiguresCompanion(')
          ..write('environmentId: $environmentId, ')
          ..write('userId: $userId, ')
          ..write('subjectId: $subjectId, ')
          ..write('figureKey: $figureKey, ')
          ..write('format: $format, ')
          ..write('content: $content, ')
          ..write('title: $title, ')
          ..write('altText: $altText, ')
          ..write('caption: $caption, ')
          ..write('display: $display, ')
          ..write('contentVersion: $contentVersion, ')
          ..write('checksum: $checksum, ')
          ..write('targetsJson: $targetsJson, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$StudyDatabase extends GeneratedDatabase {
  _$StudyDatabase(QueryExecutor e) : super(e);
  $StudyDatabaseManager get managers => $StudyDatabaseManager(this);
  late final $StudySubjectsTable studySubjects = $StudySubjectsTable(this);
  late final $StudyBooksTable studyBooks = $StudyBooksTable(this);
  late final $StudyUnitsTable studyUnits = $StudyUnitsTable(this);
  late final $StudyChaptersTable studyChapters = $StudyChaptersTable(this);
  late final $StudyLessonsTable studyLessons = $StudyLessonsTable(this);
  late final $StudyExercisesTable studyExercises = $StudyExercisesTable(this);
  late final $StudyCardsTable studyCards = $StudyCardsTable(this);
  late final $SrsStatesTable srsStates = $SrsStatesTable(this);
  late final $StudySessionsTable studySessions = $StudySessionsTable(this);
  late final $RatingEventsTable ratingEvents = $RatingEventsTable(this);
  late final $TutorMessagesTable tutorMessages = $TutorMessagesTable(this);
  late final $PendingAiOperationsTable pendingAiOperations =
      $PendingAiOperationsTable(this);
  late final $AppliedAiResultsTable appliedAiResults = $AppliedAiResultsTable(
    this,
  );
  late final $StudyLibraryMetaTable studyLibraryMeta = $StudyLibraryMetaTable(
    this,
  );
  late final $StudyDownloadsTable studyDownloads = $StudyDownloadsTable(this);
  late final $StudyFiguresTable studyFigures = $StudyFiguresTable(this);
  late final Index studySubjectsOwnerId = Index(
    'study_subjects_owner_id',
    'CREATE UNIQUE INDEX study_subjects_owner_id ON study_subjects (environment_id, user_id, id)',
  );
  late final Index studySubjectsByOwner = Index(
    'study_subjects_by_owner',
    'CREATE INDEX study_subjects_by_owner ON study_subjects (environment_id, user_id)',
  );
  late final Index studyBooksOwnerId = Index(
    'study_books_owner_id',
    'CREATE UNIQUE INDEX study_books_owner_id ON study_books (environment_id, user_id, id)',
  );
  late final Index studyBooksBySubject = Index(
    'study_books_by_subject',
    'CREATE INDEX study_books_by_subject ON study_books (environment_id, user_id, subject_id)',
  );
  late final Index studyUnitsOwnerId = Index(
    'study_units_owner_id',
    'CREATE UNIQUE INDEX study_units_owner_id ON study_units (environment_id, user_id, id)',
  );
  late final Index studyUnitsByBook = Index(
    'study_units_by_book',
    'CREATE INDEX study_units_by_book ON study_units (environment_id, user_id, book_id, position)',
  );
  late final Index studyChaptersOwnerId = Index(
    'study_chapters_owner_id',
    'CREATE UNIQUE INDEX study_chapters_owner_id ON study_chapters (environment_id, user_id, id)',
  );
  late final Index studyChaptersByUnit = Index(
    'study_chapters_by_unit',
    'CREATE INDEX study_chapters_by_unit ON study_chapters (environment_id, user_id, unit_id, position)',
  );
  late final Index studyLessonsOwnerId = Index(
    'study_lessons_owner_id',
    'CREATE UNIQUE INDEX study_lessons_owner_id ON study_lessons (environment_id, user_id, id)',
  );
  late final Index studyLessonsByChapter = Index(
    'study_lessons_by_chapter',
    'CREATE INDEX study_lessons_by_chapter ON study_lessons (environment_id, user_id, chapter_id, position)',
  );
  late final Index studyExercisesOwnerId = Index(
    'study_exercises_owner_id',
    'CREATE UNIQUE INDEX study_exercises_owner_id ON study_exercises (environment_id, user_id, id)',
  );
  late final Index studyExercisesByLesson = Index(
    'study_exercises_by_lesson',
    'CREATE INDEX study_exercises_by_lesson ON study_exercises (environment_id, user_id, lesson_id, position)',
  );
  late final Index studyCardsOwnerId = Index(
    'study_cards_owner_id',
    'CREATE UNIQUE INDEX study_cards_owner_id ON study_cards (environment_id, user_id, id)',
  );
  late final Index studyCardsBySubject = Index(
    'study_cards_by_subject',
    'CREATE INDEX study_cards_by_subject ON study_cards (environment_id, user_id, subject_id)',
  );
  late final Index studyCardsByLesson = Index(
    'study_cards_by_lesson',
    'CREATE INDEX study_cards_by_lesson ON study_cards (environment_id, user_id, lesson_id)',
  );
  late final Index srsDue = Index(
    'srs_due',
    'CREATE INDEX srs_due ON srs_states (environment_id, user_id, phase, due_at)',
  );
  late final Index studySessionsByOwner = Index(
    'study_sessions_by_owner',
    'CREATE INDEX study_sessions_by_owner ON study_sessions (environment_id, user_id, updated_at)',
  );
  late final Index ratingEventsByCard = Index(
    'rating_events_by_card',
    'CREATE INDEX rating_events_by_card ON rating_events (environment_id, user_id, card_id)',
  );
  late final Index tutorMessagesBySubject = Index(
    'tutor_messages_by_subject',
    'CREATE INDEX tutor_messages_by_subject ON tutor_messages (environment_id, user_id, subject_id, created_at)',
  );
  late final Index pendingAiByStatus = Index(
    'pending_ai_by_status',
    'CREATE INDEX pending_ai_by_status ON pending_ai_operations (environment_id, user_id, status)',
  );
  late final Index appliedAiByOwner = Index(
    'applied_ai_by_owner',
    'CREATE UNIQUE INDEX applied_ai_by_owner ON applied_ai_results (environment_id, user_id, feature, server_result_id)',
  );
  late final Index studyDownloadsByOwnerSubject = Index(
    'study_downloads_by_owner_subject',
    'CREATE INDEX study_downloads_by_owner_subject ON study_downloads (environment_id, user_id, subject_id)',
  );
  late final Index studyFiguresOwnerKey = Index(
    'study_figures_owner_key',
    'CREATE UNIQUE INDEX study_figures_owner_key ON study_figures (environment_id, user_id, subject_id, figure_key)',
  );
  late final Index studyFiguresBySubject = Index(
    'study_figures_by_subject',
    'CREATE INDEX study_figures_by_subject ON study_figures (environment_id, user_id, subject_id)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    studySubjects,
    studyBooks,
    studyUnits,
    studyChapters,
    studyLessons,
    studyExercises,
    studyCards,
    srsStates,
    studySessions,
    ratingEvents,
    tutorMessages,
    pendingAiOperations,
    appliedAiResults,
    studyLibraryMeta,
    studyDownloads,
    studyFigures,
    studySubjectsOwnerId,
    studySubjectsByOwner,
    studyBooksOwnerId,
    studyBooksBySubject,
    studyUnitsOwnerId,
    studyUnitsByBook,
    studyChaptersOwnerId,
    studyChaptersByUnit,
    studyLessonsOwnerId,
    studyLessonsByChapter,
    studyExercisesOwnerId,
    studyExercisesByLesson,
    studyCardsOwnerId,
    studyCardsBySubject,
    studyCardsByLesson,
    srsDue,
    studySessionsByOwner,
    ratingEventsByCard,
    tutorMessagesBySubject,
    pendingAiByStatus,
    appliedAiByOwner,
    studyDownloadsByOwnerSubject,
    studyFiguresOwnerKey,
    studyFiguresBySubject,
  ];
}

typedef $$StudySubjectsTableCreateCompanionBuilder =
    StudySubjectsCompanion Function({
      required String environmentId,
      required String userId,
      required String id,
      required String portableId,
      required String name,
      required String classLevel,
      Value<String?> stream,
      required String language,
      required String iconKey,
      required int color,
      Value<String> subjectFamily,
      required int createdAt,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$StudySubjectsTableUpdateCompanionBuilder =
    StudySubjectsCompanion Function({
      Value<String> environmentId,
      Value<String> userId,
      Value<String> id,
      Value<String> portableId,
      Value<String> name,
      Value<String> classLevel,
      Value<String?> stream,
      Value<String> language,
      Value<String> iconKey,
      Value<int> color,
      Value<String> subjectFamily,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int> rowid,
    });

class $$StudySubjectsTableFilterComposer
    extends Composer<_$StudyDatabase, $StudySubjectsTable> {
  $$StudySubjectsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get portableId => $composableBuilder(
    column: $table.portableId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get classLevel => $composableBuilder(
    column: $table.classLevel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get stream => $composableBuilder(
    column: $table.stream,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get language => $composableBuilder(
    column: $table.language,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get iconKey => $composableBuilder(
    column: $table.iconKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subjectFamily => $composableBuilder(
    column: $table.subjectFamily,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StudySubjectsTableOrderingComposer
    extends Composer<_$StudyDatabase, $StudySubjectsTable> {
  $$StudySubjectsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get portableId => $composableBuilder(
    column: $table.portableId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get classLevel => $composableBuilder(
    column: $table.classLevel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get stream => $composableBuilder(
    column: $table.stream,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get language => $composableBuilder(
    column: $table.language,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get iconKey => $composableBuilder(
    column: $table.iconKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subjectFamily => $composableBuilder(
    column: $table.subjectFamily,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StudySubjectsTableAnnotationComposer
    extends Composer<_$StudyDatabase, $StudySubjectsTable> {
  $$StudySubjectsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get portableId => $composableBuilder(
    column: $table.portableId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get classLevel => $composableBuilder(
    column: $table.classLevel,
    builder: (column) => column,
  );

  GeneratedColumn<String> get stream =>
      $composableBuilder(column: $table.stream, builder: (column) => column);

  GeneratedColumn<String> get language =>
      $composableBuilder(column: $table.language, builder: (column) => column);

  GeneratedColumn<String> get iconKey =>
      $composableBuilder(column: $table.iconKey, builder: (column) => column);

  GeneratedColumn<int> get color =>
      $composableBuilder(column: $table.color, builder: (column) => column);

  GeneratedColumn<String> get subjectFamily => $composableBuilder(
    column: $table.subjectFamily,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$StudySubjectsTableTableManager
    extends
        RootTableManager<
          _$StudyDatabase,
          $StudySubjectsTable,
          StudySubjectRow,
          $$StudySubjectsTableFilterComposer,
          $$StudySubjectsTableOrderingComposer,
          $$StudySubjectsTableAnnotationComposer,
          $$StudySubjectsTableCreateCompanionBuilder,
          $$StudySubjectsTableUpdateCompanionBuilder,
          (
            StudySubjectRow,
            BaseReferences<
              _$StudyDatabase,
              $StudySubjectsTable,
              StudySubjectRow
            >,
          ),
          StudySubjectRow,
          PrefetchHooks Function()
        > {
  $$StudySubjectsTableTableManager(
    _$StudyDatabase db,
    $StudySubjectsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StudySubjectsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StudySubjectsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StudySubjectsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> environmentId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> id = const Value.absent(),
                Value<String> portableId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> classLevel = const Value.absent(),
                Value<String?> stream = const Value.absent(),
                Value<String> language = const Value.absent(),
                Value<String> iconKey = const Value.absent(),
                Value<int> color = const Value.absent(),
                Value<String> subjectFamily = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StudySubjectsCompanion(
                environmentId: environmentId,
                userId: userId,
                id: id,
                portableId: portableId,
                name: name,
                classLevel: classLevel,
                stream: stream,
                language: language,
                iconKey: iconKey,
                color: color,
                subjectFamily: subjectFamily,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String environmentId,
                required String userId,
                required String id,
                required String portableId,
                required String name,
                required String classLevel,
                Value<String?> stream = const Value.absent(),
                required String language,
                required String iconKey,
                required int color,
                Value<String> subjectFamily = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => StudySubjectsCompanion.insert(
                environmentId: environmentId,
                userId: userId,
                id: id,
                portableId: portableId,
                name: name,
                classLevel: classLevel,
                stream: stream,
                language: language,
                iconKey: iconKey,
                color: color,
                subjectFamily: subjectFamily,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$StudySubjectsTableProcessedTableManager =
    ProcessedTableManager<
      _$StudyDatabase,
      $StudySubjectsTable,
      StudySubjectRow,
      $$StudySubjectsTableFilterComposer,
      $$StudySubjectsTableOrderingComposer,
      $$StudySubjectsTableAnnotationComposer,
      $$StudySubjectsTableCreateCompanionBuilder,
      $$StudySubjectsTableUpdateCompanionBuilder,
      (
        StudySubjectRow,
        BaseReferences<_$StudyDatabase, $StudySubjectsTable, StudySubjectRow>,
      ),
      StudySubjectRow,
      PrefetchHooks Function()
    >;
typedef $$StudyBooksTableCreateCompanionBuilder =
    StudyBooksCompanion Function({
      required String environmentId,
      required String userId,
      required String id,
      required String portableId,
      required String subjectId,
      required String title,
      Value<String?> author,
      Value<String?> edition,
      Value<String?> publisher,
      Value<int?> year,
      Value<int?> totalPages,
      required int createdAt,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$StudyBooksTableUpdateCompanionBuilder =
    StudyBooksCompanion Function({
      Value<String> environmentId,
      Value<String> userId,
      Value<String> id,
      Value<String> portableId,
      Value<String> subjectId,
      Value<String> title,
      Value<String?> author,
      Value<String?> edition,
      Value<String?> publisher,
      Value<int?> year,
      Value<int?> totalPages,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int> rowid,
    });

class $$StudyBooksTableFilterComposer
    extends Composer<_$StudyDatabase, $StudyBooksTable> {
  $$StudyBooksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get portableId => $composableBuilder(
    column: $table.portableId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subjectId => $composableBuilder(
    column: $table.subjectId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get author => $composableBuilder(
    column: $table.author,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get edition => $composableBuilder(
    column: $table.edition,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get publisher => $composableBuilder(
    column: $table.publisher,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get year => $composableBuilder(
    column: $table.year,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalPages => $composableBuilder(
    column: $table.totalPages,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StudyBooksTableOrderingComposer
    extends Composer<_$StudyDatabase, $StudyBooksTable> {
  $$StudyBooksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get portableId => $composableBuilder(
    column: $table.portableId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subjectId => $composableBuilder(
    column: $table.subjectId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get author => $composableBuilder(
    column: $table.author,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get edition => $composableBuilder(
    column: $table.edition,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get publisher => $composableBuilder(
    column: $table.publisher,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get year => $composableBuilder(
    column: $table.year,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalPages => $composableBuilder(
    column: $table.totalPages,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StudyBooksTableAnnotationComposer
    extends Composer<_$StudyDatabase, $StudyBooksTable> {
  $$StudyBooksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get portableId => $composableBuilder(
    column: $table.portableId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get subjectId =>
      $composableBuilder(column: $table.subjectId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get author =>
      $composableBuilder(column: $table.author, builder: (column) => column);

  GeneratedColumn<String> get edition =>
      $composableBuilder(column: $table.edition, builder: (column) => column);

  GeneratedColumn<String> get publisher =>
      $composableBuilder(column: $table.publisher, builder: (column) => column);

  GeneratedColumn<int> get year =>
      $composableBuilder(column: $table.year, builder: (column) => column);

  GeneratedColumn<int> get totalPages => $composableBuilder(
    column: $table.totalPages,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$StudyBooksTableTableManager
    extends
        RootTableManager<
          _$StudyDatabase,
          $StudyBooksTable,
          StudyBookRow,
          $$StudyBooksTableFilterComposer,
          $$StudyBooksTableOrderingComposer,
          $$StudyBooksTableAnnotationComposer,
          $$StudyBooksTableCreateCompanionBuilder,
          $$StudyBooksTableUpdateCompanionBuilder,
          (
            StudyBookRow,
            BaseReferences<_$StudyDatabase, $StudyBooksTable, StudyBookRow>,
          ),
          StudyBookRow,
          PrefetchHooks Function()
        > {
  $$StudyBooksTableTableManager(_$StudyDatabase db, $StudyBooksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StudyBooksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StudyBooksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StudyBooksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> environmentId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> id = const Value.absent(),
                Value<String> portableId = const Value.absent(),
                Value<String> subjectId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> author = const Value.absent(),
                Value<String?> edition = const Value.absent(),
                Value<String?> publisher = const Value.absent(),
                Value<int?> year = const Value.absent(),
                Value<int?> totalPages = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StudyBooksCompanion(
                environmentId: environmentId,
                userId: userId,
                id: id,
                portableId: portableId,
                subjectId: subjectId,
                title: title,
                author: author,
                edition: edition,
                publisher: publisher,
                year: year,
                totalPages: totalPages,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String environmentId,
                required String userId,
                required String id,
                required String portableId,
                required String subjectId,
                required String title,
                Value<String?> author = const Value.absent(),
                Value<String?> edition = const Value.absent(),
                Value<String?> publisher = const Value.absent(),
                Value<int?> year = const Value.absent(),
                Value<int?> totalPages = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => StudyBooksCompanion.insert(
                environmentId: environmentId,
                userId: userId,
                id: id,
                portableId: portableId,
                subjectId: subjectId,
                title: title,
                author: author,
                edition: edition,
                publisher: publisher,
                year: year,
                totalPages: totalPages,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$StudyBooksTableProcessedTableManager =
    ProcessedTableManager<
      _$StudyDatabase,
      $StudyBooksTable,
      StudyBookRow,
      $$StudyBooksTableFilterComposer,
      $$StudyBooksTableOrderingComposer,
      $$StudyBooksTableAnnotationComposer,
      $$StudyBooksTableCreateCompanionBuilder,
      $$StudyBooksTableUpdateCompanionBuilder,
      (
        StudyBookRow,
        BaseReferences<_$StudyDatabase, $StudyBooksTable, StudyBookRow>,
      ),
      StudyBookRow,
      PrefetchHooks Function()
    >;
typedef $$StudyUnitsTableCreateCompanionBuilder =
    StudyUnitsCompanion Function({
      required String environmentId,
      required String userId,
      required String id,
      required String portableId,
      required String bookId,
      required String title,
      required int position,
      Value<String?> description,
      Value<int> rowid,
    });
typedef $$StudyUnitsTableUpdateCompanionBuilder =
    StudyUnitsCompanion Function({
      Value<String> environmentId,
      Value<String> userId,
      Value<String> id,
      Value<String> portableId,
      Value<String> bookId,
      Value<String> title,
      Value<int> position,
      Value<String?> description,
      Value<int> rowid,
    });

class $$StudyUnitsTableFilterComposer
    extends Composer<_$StudyDatabase, $StudyUnitsTable> {
  $$StudyUnitsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get portableId => $composableBuilder(
    column: $table.portableId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bookId => $composableBuilder(
    column: $table.bookId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StudyUnitsTableOrderingComposer
    extends Composer<_$StudyDatabase, $StudyUnitsTable> {
  $$StudyUnitsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get portableId => $composableBuilder(
    column: $table.portableId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bookId => $composableBuilder(
    column: $table.bookId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StudyUnitsTableAnnotationComposer
    extends Composer<_$StudyDatabase, $StudyUnitsTable> {
  $$StudyUnitsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get portableId => $composableBuilder(
    column: $table.portableId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get bookId =>
      $composableBuilder(column: $table.bookId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );
}

class $$StudyUnitsTableTableManager
    extends
        RootTableManager<
          _$StudyDatabase,
          $StudyUnitsTable,
          StudyUnitRow,
          $$StudyUnitsTableFilterComposer,
          $$StudyUnitsTableOrderingComposer,
          $$StudyUnitsTableAnnotationComposer,
          $$StudyUnitsTableCreateCompanionBuilder,
          $$StudyUnitsTableUpdateCompanionBuilder,
          (
            StudyUnitRow,
            BaseReferences<_$StudyDatabase, $StudyUnitsTable, StudyUnitRow>,
          ),
          StudyUnitRow,
          PrefetchHooks Function()
        > {
  $$StudyUnitsTableTableManager(_$StudyDatabase db, $StudyUnitsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StudyUnitsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StudyUnitsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StudyUnitsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> environmentId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> id = const Value.absent(),
                Value<String> portableId = const Value.absent(),
                Value<String> bookId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StudyUnitsCompanion(
                environmentId: environmentId,
                userId: userId,
                id: id,
                portableId: portableId,
                bookId: bookId,
                title: title,
                position: position,
                description: description,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String environmentId,
                required String userId,
                required String id,
                required String portableId,
                required String bookId,
                required String title,
                required int position,
                Value<String?> description = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StudyUnitsCompanion.insert(
                environmentId: environmentId,
                userId: userId,
                id: id,
                portableId: portableId,
                bookId: bookId,
                title: title,
                position: position,
                description: description,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$StudyUnitsTableProcessedTableManager =
    ProcessedTableManager<
      _$StudyDatabase,
      $StudyUnitsTable,
      StudyUnitRow,
      $$StudyUnitsTableFilterComposer,
      $$StudyUnitsTableOrderingComposer,
      $$StudyUnitsTableAnnotationComposer,
      $$StudyUnitsTableCreateCompanionBuilder,
      $$StudyUnitsTableUpdateCompanionBuilder,
      (
        StudyUnitRow,
        BaseReferences<_$StudyDatabase, $StudyUnitsTable, StudyUnitRow>,
      ),
      StudyUnitRow,
      PrefetchHooks Function()
    >;
typedef $$StudyChaptersTableCreateCompanionBuilder =
    StudyChaptersCompanion Function({
      required String environmentId,
      required String userId,
      required String id,
      required String portableId,
      required String unitId,
      required String title,
      required int position,
      required bool isImplicit,
      Value<int?> pageStart,
      Value<int?> pageEnd,
      Value<int> rowid,
    });
typedef $$StudyChaptersTableUpdateCompanionBuilder =
    StudyChaptersCompanion Function({
      Value<String> environmentId,
      Value<String> userId,
      Value<String> id,
      Value<String> portableId,
      Value<String> unitId,
      Value<String> title,
      Value<int> position,
      Value<bool> isImplicit,
      Value<int?> pageStart,
      Value<int?> pageEnd,
      Value<int> rowid,
    });

class $$StudyChaptersTableFilterComposer
    extends Composer<_$StudyDatabase, $StudyChaptersTable> {
  $$StudyChaptersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get portableId => $composableBuilder(
    column: $table.portableId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unitId => $composableBuilder(
    column: $table.unitId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isImplicit => $composableBuilder(
    column: $table.isImplicit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pageStart => $composableBuilder(
    column: $table.pageStart,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pageEnd => $composableBuilder(
    column: $table.pageEnd,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StudyChaptersTableOrderingComposer
    extends Composer<_$StudyDatabase, $StudyChaptersTable> {
  $$StudyChaptersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get portableId => $composableBuilder(
    column: $table.portableId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unitId => $composableBuilder(
    column: $table.unitId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isImplicit => $composableBuilder(
    column: $table.isImplicit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pageStart => $composableBuilder(
    column: $table.pageStart,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pageEnd => $composableBuilder(
    column: $table.pageEnd,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StudyChaptersTableAnnotationComposer
    extends Composer<_$StudyDatabase, $StudyChaptersTable> {
  $$StudyChaptersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get portableId => $composableBuilder(
    column: $table.portableId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get unitId =>
      $composableBuilder(column: $table.unitId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<bool> get isImplicit => $composableBuilder(
    column: $table.isImplicit,
    builder: (column) => column,
  );

  GeneratedColumn<int> get pageStart =>
      $composableBuilder(column: $table.pageStart, builder: (column) => column);

  GeneratedColumn<int> get pageEnd =>
      $composableBuilder(column: $table.pageEnd, builder: (column) => column);
}

class $$StudyChaptersTableTableManager
    extends
        RootTableManager<
          _$StudyDatabase,
          $StudyChaptersTable,
          StudyChapterRow,
          $$StudyChaptersTableFilterComposer,
          $$StudyChaptersTableOrderingComposer,
          $$StudyChaptersTableAnnotationComposer,
          $$StudyChaptersTableCreateCompanionBuilder,
          $$StudyChaptersTableUpdateCompanionBuilder,
          (
            StudyChapterRow,
            BaseReferences<
              _$StudyDatabase,
              $StudyChaptersTable,
              StudyChapterRow
            >,
          ),
          StudyChapterRow,
          PrefetchHooks Function()
        > {
  $$StudyChaptersTableTableManager(
    _$StudyDatabase db,
    $StudyChaptersTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StudyChaptersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StudyChaptersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StudyChaptersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> environmentId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> id = const Value.absent(),
                Value<String> portableId = const Value.absent(),
                Value<String> unitId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<bool> isImplicit = const Value.absent(),
                Value<int?> pageStart = const Value.absent(),
                Value<int?> pageEnd = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StudyChaptersCompanion(
                environmentId: environmentId,
                userId: userId,
                id: id,
                portableId: portableId,
                unitId: unitId,
                title: title,
                position: position,
                isImplicit: isImplicit,
                pageStart: pageStart,
                pageEnd: pageEnd,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String environmentId,
                required String userId,
                required String id,
                required String portableId,
                required String unitId,
                required String title,
                required int position,
                required bool isImplicit,
                Value<int?> pageStart = const Value.absent(),
                Value<int?> pageEnd = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StudyChaptersCompanion.insert(
                environmentId: environmentId,
                userId: userId,
                id: id,
                portableId: portableId,
                unitId: unitId,
                title: title,
                position: position,
                isImplicit: isImplicit,
                pageStart: pageStart,
                pageEnd: pageEnd,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$StudyChaptersTableProcessedTableManager =
    ProcessedTableManager<
      _$StudyDatabase,
      $StudyChaptersTable,
      StudyChapterRow,
      $$StudyChaptersTableFilterComposer,
      $$StudyChaptersTableOrderingComposer,
      $$StudyChaptersTableAnnotationComposer,
      $$StudyChaptersTableCreateCompanionBuilder,
      $$StudyChaptersTableUpdateCompanionBuilder,
      (
        StudyChapterRow,
        BaseReferences<_$StudyDatabase, $StudyChaptersTable, StudyChapterRow>,
      ),
      StudyChapterRow,
      PrefetchHooks Function()
    >;
typedef $$StudyLessonsTableCreateCompanionBuilder =
    StudyLessonsCompanion Function({
      required String environmentId,
      required String userId,
      required String id,
      required String portableId,
      required String chapterId,
      required String title,
      required int position,
      Value<int?> pageStart,
      Value<int?> pageEnd,
      required String content,
      required String topicKeysJson,
      required String pageSegmentsJson,
      Value<String> partsJson,
      Value<int> contentVersion,
      Value<String?> externalId,
      required int revision,
      Value<int?> completedAt,
      Value<int> rowid,
    });
typedef $$StudyLessonsTableUpdateCompanionBuilder =
    StudyLessonsCompanion Function({
      Value<String> environmentId,
      Value<String> userId,
      Value<String> id,
      Value<String> portableId,
      Value<String> chapterId,
      Value<String> title,
      Value<int> position,
      Value<int?> pageStart,
      Value<int?> pageEnd,
      Value<String> content,
      Value<String> topicKeysJson,
      Value<String> pageSegmentsJson,
      Value<String> partsJson,
      Value<int> contentVersion,
      Value<String?> externalId,
      Value<int> revision,
      Value<int?> completedAt,
      Value<int> rowid,
    });

class $$StudyLessonsTableFilterComposer
    extends Composer<_$StudyDatabase, $StudyLessonsTable> {
  $$StudyLessonsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get portableId => $composableBuilder(
    column: $table.portableId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get chapterId => $composableBuilder(
    column: $table.chapterId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pageStart => $composableBuilder(
    column: $table.pageStart,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pageEnd => $composableBuilder(
    column: $table.pageEnd,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get content => $composableBuilder(
    column: $table.content,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get topicKeysJson => $composableBuilder(
    column: $table.topicKeysJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pageSegmentsJson => $composableBuilder(
    column: $table.pageSegmentsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get partsJson => $composableBuilder(
    column: $table.partsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get contentVersion => $composableBuilder(
    column: $table.contentVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get externalId => $composableBuilder(
    column: $table.externalId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StudyLessonsTableOrderingComposer
    extends Composer<_$StudyDatabase, $StudyLessonsTable> {
  $$StudyLessonsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get portableId => $composableBuilder(
    column: $table.portableId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get chapterId => $composableBuilder(
    column: $table.chapterId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pageStart => $composableBuilder(
    column: $table.pageStart,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pageEnd => $composableBuilder(
    column: $table.pageEnd,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get content => $composableBuilder(
    column: $table.content,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get topicKeysJson => $composableBuilder(
    column: $table.topicKeysJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pageSegmentsJson => $composableBuilder(
    column: $table.pageSegmentsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get partsJson => $composableBuilder(
    column: $table.partsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get contentVersion => $composableBuilder(
    column: $table.contentVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get externalId => $composableBuilder(
    column: $table.externalId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StudyLessonsTableAnnotationComposer
    extends Composer<_$StudyDatabase, $StudyLessonsTable> {
  $$StudyLessonsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get portableId => $composableBuilder(
    column: $table.portableId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get chapterId =>
      $composableBuilder(column: $table.chapterId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<int> get pageStart =>
      $composableBuilder(column: $table.pageStart, builder: (column) => column);

  GeneratedColumn<int> get pageEnd =>
      $composableBuilder(column: $table.pageEnd, builder: (column) => column);

  GeneratedColumn<String> get content =>
      $composableBuilder(column: $table.content, builder: (column) => column);

  GeneratedColumn<String> get topicKeysJson => $composableBuilder(
    column: $table.topicKeysJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get pageSegmentsJson => $composableBuilder(
    column: $table.pageSegmentsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get partsJson =>
      $composableBuilder(column: $table.partsJson, builder: (column) => column);

  GeneratedColumn<int> get contentVersion => $composableBuilder(
    column: $table.contentVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get externalId => $composableBuilder(
    column: $table.externalId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumn<int> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => column,
  );
}

class $$StudyLessonsTableTableManager
    extends
        RootTableManager<
          _$StudyDatabase,
          $StudyLessonsTable,
          StudyLessonRow,
          $$StudyLessonsTableFilterComposer,
          $$StudyLessonsTableOrderingComposer,
          $$StudyLessonsTableAnnotationComposer,
          $$StudyLessonsTableCreateCompanionBuilder,
          $$StudyLessonsTableUpdateCompanionBuilder,
          (
            StudyLessonRow,
            BaseReferences<_$StudyDatabase, $StudyLessonsTable, StudyLessonRow>,
          ),
          StudyLessonRow,
          PrefetchHooks Function()
        > {
  $$StudyLessonsTableTableManager(_$StudyDatabase db, $StudyLessonsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StudyLessonsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StudyLessonsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StudyLessonsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> environmentId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> id = const Value.absent(),
                Value<String> portableId = const Value.absent(),
                Value<String> chapterId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<int?> pageStart = const Value.absent(),
                Value<int?> pageEnd = const Value.absent(),
                Value<String> content = const Value.absent(),
                Value<String> topicKeysJson = const Value.absent(),
                Value<String> pageSegmentsJson = const Value.absent(),
                Value<String> partsJson = const Value.absent(),
                Value<int> contentVersion = const Value.absent(),
                Value<String?> externalId = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<int?> completedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StudyLessonsCompanion(
                environmentId: environmentId,
                userId: userId,
                id: id,
                portableId: portableId,
                chapterId: chapterId,
                title: title,
                position: position,
                pageStart: pageStart,
                pageEnd: pageEnd,
                content: content,
                topicKeysJson: topicKeysJson,
                pageSegmentsJson: pageSegmentsJson,
                partsJson: partsJson,
                contentVersion: contentVersion,
                externalId: externalId,
                revision: revision,
                completedAt: completedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String environmentId,
                required String userId,
                required String id,
                required String portableId,
                required String chapterId,
                required String title,
                required int position,
                Value<int?> pageStart = const Value.absent(),
                Value<int?> pageEnd = const Value.absent(),
                required String content,
                required String topicKeysJson,
                required String pageSegmentsJson,
                Value<String> partsJson = const Value.absent(),
                Value<int> contentVersion = const Value.absent(),
                Value<String?> externalId = const Value.absent(),
                required int revision,
                Value<int?> completedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StudyLessonsCompanion.insert(
                environmentId: environmentId,
                userId: userId,
                id: id,
                portableId: portableId,
                chapterId: chapterId,
                title: title,
                position: position,
                pageStart: pageStart,
                pageEnd: pageEnd,
                content: content,
                topicKeysJson: topicKeysJson,
                pageSegmentsJson: pageSegmentsJson,
                partsJson: partsJson,
                contentVersion: contentVersion,
                externalId: externalId,
                revision: revision,
                completedAt: completedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$StudyLessonsTableProcessedTableManager =
    ProcessedTableManager<
      _$StudyDatabase,
      $StudyLessonsTable,
      StudyLessonRow,
      $$StudyLessonsTableFilterComposer,
      $$StudyLessonsTableOrderingComposer,
      $$StudyLessonsTableAnnotationComposer,
      $$StudyLessonsTableCreateCompanionBuilder,
      $$StudyLessonsTableUpdateCompanionBuilder,
      (
        StudyLessonRow,
        BaseReferences<_$StudyDatabase, $StudyLessonsTable, StudyLessonRow>,
      ),
      StudyLessonRow,
      PrefetchHooks Function()
    >;
typedef $$StudyExercisesTableCreateCompanionBuilder =
    StudyExercisesCompanion Function({
      required String environmentId,
      required String userId,
      required String id,
      required String portableId,
      required String lessonId,
      Value<String?> partId,
      required int position,
      required String type,
      required String promptText,
      Value<String?> stimulusText,
      required String optionsJson,
      required double marks,
      required String markingMethod,
      required int contentRevision,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$StudyExercisesTableUpdateCompanionBuilder =
    StudyExercisesCompanion Function({
      Value<String> environmentId,
      Value<String> userId,
      Value<String> id,
      Value<String> portableId,
      Value<String> lessonId,
      Value<String?> partId,
      Value<int> position,
      Value<String> type,
      Value<String> promptText,
      Value<String?> stimulusText,
      Value<String> optionsJson,
      Value<double> marks,
      Value<String> markingMethod,
      Value<int> contentRevision,
      Value<int> updatedAt,
      Value<int> rowid,
    });

class $$StudyExercisesTableFilterComposer
    extends Composer<_$StudyDatabase, $StudyExercisesTable> {
  $$StudyExercisesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get portableId => $composableBuilder(
    column: $table.portableId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lessonId => $composableBuilder(
    column: $table.lessonId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get partId => $composableBuilder(
    column: $table.partId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get promptText => $composableBuilder(
    column: $table.promptText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get stimulusText => $composableBuilder(
    column: $table.stimulusText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get optionsJson => $composableBuilder(
    column: $table.optionsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get marks => $composableBuilder(
    column: $table.marks,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get markingMethod => $composableBuilder(
    column: $table.markingMethod,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get contentRevision => $composableBuilder(
    column: $table.contentRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StudyExercisesTableOrderingComposer
    extends Composer<_$StudyDatabase, $StudyExercisesTable> {
  $$StudyExercisesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get portableId => $composableBuilder(
    column: $table.portableId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lessonId => $composableBuilder(
    column: $table.lessonId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get partId => $composableBuilder(
    column: $table.partId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get promptText => $composableBuilder(
    column: $table.promptText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get stimulusText => $composableBuilder(
    column: $table.stimulusText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get optionsJson => $composableBuilder(
    column: $table.optionsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get marks => $composableBuilder(
    column: $table.marks,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get markingMethod => $composableBuilder(
    column: $table.markingMethod,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get contentRevision => $composableBuilder(
    column: $table.contentRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StudyExercisesTableAnnotationComposer
    extends Composer<_$StudyDatabase, $StudyExercisesTable> {
  $$StudyExercisesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get portableId => $composableBuilder(
    column: $table.portableId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lessonId =>
      $composableBuilder(column: $table.lessonId, builder: (column) => column);

  GeneratedColumn<String> get partId =>
      $composableBuilder(column: $table.partId, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get promptText => $composableBuilder(
    column: $table.promptText,
    builder: (column) => column,
  );

  GeneratedColumn<String> get stimulusText => $composableBuilder(
    column: $table.stimulusText,
    builder: (column) => column,
  );

  GeneratedColumn<String> get optionsJson => $composableBuilder(
    column: $table.optionsJson,
    builder: (column) => column,
  );

  GeneratedColumn<double> get marks =>
      $composableBuilder(column: $table.marks, builder: (column) => column);

  GeneratedColumn<String> get markingMethod => $composableBuilder(
    column: $table.markingMethod,
    builder: (column) => column,
  );

  GeneratedColumn<int> get contentRevision => $composableBuilder(
    column: $table.contentRevision,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$StudyExercisesTableTableManager
    extends
        RootTableManager<
          _$StudyDatabase,
          $StudyExercisesTable,
          StudyExerciseRow,
          $$StudyExercisesTableFilterComposer,
          $$StudyExercisesTableOrderingComposer,
          $$StudyExercisesTableAnnotationComposer,
          $$StudyExercisesTableCreateCompanionBuilder,
          $$StudyExercisesTableUpdateCompanionBuilder,
          (
            StudyExerciseRow,
            BaseReferences<
              _$StudyDatabase,
              $StudyExercisesTable,
              StudyExerciseRow
            >,
          ),
          StudyExerciseRow,
          PrefetchHooks Function()
        > {
  $$StudyExercisesTableTableManager(
    _$StudyDatabase db,
    $StudyExercisesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StudyExercisesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StudyExercisesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StudyExercisesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> environmentId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> id = const Value.absent(),
                Value<String> portableId = const Value.absent(),
                Value<String> lessonId = const Value.absent(),
                Value<String?> partId = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String> promptText = const Value.absent(),
                Value<String?> stimulusText = const Value.absent(),
                Value<String> optionsJson = const Value.absent(),
                Value<double> marks = const Value.absent(),
                Value<String> markingMethod = const Value.absent(),
                Value<int> contentRevision = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StudyExercisesCompanion(
                environmentId: environmentId,
                userId: userId,
                id: id,
                portableId: portableId,
                lessonId: lessonId,
                partId: partId,
                position: position,
                type: type,
                promptText: promptText,
                stimulusText: stimulusText,
                optionsJson: optionsJson,
                marks: marks,
                markingMethod: markingMethod,
                contentRevision: contentRevision,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String environmentId,
                required String userId,
                required String id,
                required String portableId,
                required String lessonId,
                Value<String?> partId = const Value.absent(),
                required int position,
                required String type,
                required String promptText,
                Value<String?> stimulusText = const Value.absent(),
                required String optionsJson,
                required double marks,
                required String markingMethod,
                required int contentRevision,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => StudyExercisesCompanion.insert(
                environmentId: environmentId,
                userId: userId,
                id: id,
                portableId: portableId,
                lessonId: lessonId,
                partId: partId,
                position: position,
                type: type,
                promptText: promptText,
                stimulusText: stimulusText,
                optionsJson: optionsJson,
                marks: marks,
                markingMethod: markingMethod,
                contentRevision: contentRevision,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$StudyExercisesTableProcessedTableManager =
    ProcessedTableManager<
      _$StudyDatabase,
      $StudyExercisesTable,
      StudyExerciseRow,
      $$StudyExercisesTableFilterComposer,
      $$StudyExercisesTableOrderingComposer,
      $$StudyExercisesTableAnnotationComposer,
      $$StudyExercisesTableCreateCompanionBuilder,
      $$StudyExercisesTableUpdateCompanionBuilder,
      (
        StudyExerciseRow,
        BaseReferences<_$StudyDatabase, $StudyExercisesTable, StudyExerciseRow>,
      ),
      StudyExerciseRow,
      PrefetchHooks Function()
    >;
typedef $$StudyCardsTableCreateCompanionBuilder =
    StudyCardsCompanion Function({
      required String environmentId,
      required String userId,
      required String id,
      required String portableId,
      required String subjectId,
      Value<String?> lessonId,
      required String front,
      required String back,
      Value<String?> hint,
      required String tagsJson,
      required String source,
      Value<String?> sourceBatchId,
      Value<String> frontBlocksJson,
      Value<String> hintBlocksJson,
      Value<String> backBlocksJson,
      Value<String> sourceRefsJson,
      Value<String> studyFormat,
      Value<String> knowledgeKindsJson,
      Value<String?> assessmentAction,
      Value<int> contentVersion,
      Value<int> contentRevision,
      required int createdAt,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$StudyCardsTableUpdateCompanionBuilder =
    StudyCardsCompanion Function({
      Value<String> environmentId,
      Value<String> userId,
      Value<String> id,
      Value<String> portableId,
      Value<String> subjectId,
      Value<String?> lessonId,
      Value<String> front,
      Value<String> back,
      Value<String?> hint,
      Value<String> tagsJson,
      Value<String> source,
      Value<String?> sourceBatchId,
      Value<String> frontBlocksJson,
      Value<String> hintBlocksJson,
      Value<String> backBlocksJson,
      Value<String> sourceRefsJson,
      Value<String> studyFormat,
      Value<String> knowledgeKindsJson,
      Value<String?> assessmentAction,
      Value<int> contentVersion,
      Value<int> contentRevision,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int> rowid,
    });

class $$StudyCardsTableFilterComposer
    extends Composer<_$StudyDatabase, $StudyCardsTable> {
  $$StudyCardsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get portableId => $composableBuilder(
    column: $table.portableId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subjectId => $composableBuilder(
    column: $table.subjectId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lessonId => $composableBuilder(
    column: $table.lessonId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get front => $composableBuilder(
    column: $table.front,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get back => $composableBuilder(
    column: $table.back,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hint => $composableBuilder(
    column: $table.hint,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tagsJson => $composableBuilder(
    column: $table.tagsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceBatchId => $composableBuilder(
    column: $table.sourceBatchId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get frontBlocksJson => $composableBuilder(
    column: $table.frontBlocksJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hintBlocksJson => $composableBuilder(
    column: $table.hintBlocksJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get backBlocksJson => $composableBuilder(
    column: $table.backBlocksJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceRefsJson => $composableBuilder(
    column: $table.sourceRefsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get studyFormat => $composableBuilder(
    column: $table.studyFormat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get knowledgeKindsJson => $composableBuilder(
    column: $table.knowledgeKindsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get assessmentAction => $composableBuilder(
    column: $table.assessmentAction,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get contentVersion => $composableBuilder(
    column: $table.contentVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get contentRevision => $composableBuilder(
    column: $table.contentRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StudyCardsTableOrderingComposer
    extends Composer<_$StudyDatabase, $StudyCardsTable> {
  $$StudyCardsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get portableId => $composableBuilder(
    column: $table.portableId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subjectId => $composableBuilder(
    column: $table.subjectId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lessonId => $composableBuilder(
    column: $table.lessonId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get front => $composableBuilder(
    column: $table.front,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get back => $composableBuilder(
    column: $table.back,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hint => $composableBuilder(
    column: $table.hint,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tagsJson => $composableBuilder(
    column: $table.tagsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceBatchId => $composableBuilder(
    column: $table.sourceBatchId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get frontBlocksJson => $composableBuilder(
    column: $table.frontBlocksJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hintBlocksJson => $composableBuilder(
    column: $table.hintBlocksJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get backBlocksJson => $composableBuilder(
    column: $table.backBlocksJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceRefsJson => $composableBuilder(
    column: $table.sourceRefsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get studyFormat => $composableBuilder(
    column: $table.studyFormat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get knowledgeKindsJson => $composableBuilder(
    column: $table.knowledgeKindsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get assessmentAction => $composableBuilder(
    column: $table.assessmentAction,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get contentVersion => $composableBuilder(
    column: $table.contentVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get contentRevision => $composableBuilder(
    column: $table.contentRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StudyCardsTableAnnotationComposer
    extends Composer<_$StudyDatabase, $StudyCardsTable> {
  $$StudyCardsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get portableId => $composableBuilder(
    column: $table.portableId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get subjectId =>
      $composableBuilder(column: $table.subjectId, builder: (column) => column);

  GeneratedColumn<String> get lessonId =>
      $composableBuilder(column: $table.lessonId, builder: (column) => column);

  GeneratedColumn<String> get front =>
      $composableBuilder(column: $table.front, builder: (column) => column);

  GeneratedColumn<String> get back =>
      $composableBuilder(column: $table.back, builder: (column) => column);

  GeneratedColumn<String> get hint =>
      $composableBuilder(column: $table.hint, builder: (column) => column);

  GeneratedColumn<String> get tagsJson =>
      $composableBuilder(column: $table.tagsJson, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get sourceBatchId => $composableBuilder(
    column: $table.sourceBatchId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get frontBlocksJson => $composableBuilder(
    column: $table.frontBlocksJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get hintBlocksJson => $composableBuilder(
    column: $table.hintBlocksJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get backBlocksJson => $composableBuilder(
    column: $table.backBlocksJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceRefsJson => $composableBuilder(
    column: $table.sourceRefsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get studyFormat => $composableBuilder(
    column: $table.studyFormat,
    builder: (column) => column,
  );

  GeneratedColumn<String> get knowledgeKindsJson => $composableBuilder(
    column: $table.knowledgeKindsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get assessmentAction => $composableBuilder(
    column: $table.assessmentAction,
    builder: (column) => column,
  );

  GeneratedColumn<int> get contentVersion => $composableBuilder(
    column: $table.contentVersion,
    builder: (column) => column,
  );

  GeneratedColumn<int> get contentRevision => $composableBuilder(
    column: $table.contentRevision,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$StudyCardsTableTableManager
    extends
        RootTableManager<
          _$StudyDatabase,
          $StudyCardsTable,
          StudyCardRow,
          $$StudyCardsTableFilterComposer,
          $$StudyCardsTableOrderingComposer,
          $$StudyCardsTableAnnotationComposer,
          $$StudyCardsTableCreateCompanionBuilder,
          $$StudyCardsTableUpdateCompanionBuilder,
          (
            StudyCardRow,
            BaseReferences<_$StudyDatabase, $StudyCardsTable, StudyCardRow>,
          ),
          StudyCardRow,
          PrefetchHooks Function()
        > {
  $$StudyCardsTableTableManager(_$StudyDatabase db, $StudyCardsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StudyCardsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StudyCardsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StudyCardsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> environmentId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> id = const Value.absent(),
                Value<String> portableId = const Value.absent(),
                Value<String> subjectId = const Value.absent(),
                Value<String?> lessonId = const Value.absent(),
                Value<String> front = const Value.absent(),
                Value<String> back = const Value.absent(),
                Value<String?> hint = const Value.absent(),
                Value<String> tagsJson = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String?> sourceBatchId = const Value.absent(),
                Value<String> frontBlocksJson = const Value.absent(),
                Value<String> hintBlocksJson = const Value.absent(),
                Value<String> backBlocksJson = const Value.absent(),
                Value<String> sourceRefsJson = const Value.absent(),
                Value<String> studyFormat = const Value.absent(),
                Value<String> knowledgeKindsJson = const Value.absent(),
                Value<String?> assessmentAction = const Value.absent(),
                Value<int> contentVersion = const Value.absent(),
                Value<int> contentRevision = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StudyCardsCompanion(
                environmentId: environmentId,
                userId: userId,
                id: id,
                portableId: portableId,
                subjectId: subjectId,
                lessonId: lessonId,
                front: front,
                back: back,
                hint: hint,
                tagsJson: tagsJson,
                source: source,
                sourceBatchId: sourceBatchId,
                frontBlocksJson: frontBlocksJson,
                hintBlocksJson: hintBlocksJson,
                backBlocksJson: backBlocksJson,
                sourceRefsJson: sourceRefsJson,
                studyFormat: studyFormat,
                knowledgeKindsJson: knowledgeKindsJson,
                assessmentAction: assessmentAction,
                contentVersion: contentVersion,
                contentRevision: contentRevision,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String environmentId,
                required String userId,
                required String id,
                required String portableId,
                required String subjectId,
                Value<String?> lessonId = const Value.absent(),
                required String front,
                required String back,
                Value<String?> hint = const Value.absent(),
                required String tagsJson,
                required String source,
                Value<String?> sourceBatchId = const Value.absent(),
                Value<String> frontBlocksJson = const Value.absent(),
                Value<String> hintBlocksJson = const Value.absent(),
                Value<String> backBlocksJson = const Value.absent(),
                Value<String> sourceRefsJson = const Value.absent(),
                Value<String> studyFormat = const Value.absent(),
                Value<String> knowledgeKindsJson = const Value.absent(),
                Value<String?> assessmentAction = const Value.absent(),
                Value<int> contentVersion = const Value.absent(),
                Value<int> contentRevision = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => StudyCardsCompanion.insert(
                environmentId: environmentId,
                userId: userId,
                id: id,
                portableId: portableId,
                subjectId: subjectId,
                lessonId: lessonId,
                front: front,
                back: back,
                hint: hint,
                tagsJson: tagsJson,
                source: source,
                sourceBatchId: sourceBatchId,
                frontBlocksJson: frontBlocksJson,
                hintBlocksJson: hintBlocksJson,
                backBlocksJson: backBlocksJson,
                sourceRefsJson: sourceRefsJson,
                studyFormat: studyFormat,
                knowledgeKindsJson: knowledgeKindsJson,
                assessmentAction: assessmentAction,
                contentVersion: contentVersion,
                contentRevision: contentRevision,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$StudyCardsTableProcessedTableManager =
    ProcessedTableManager<
      _$StudyDatabase,
      $StudyCardsTable,
      StudyCardRow,
      $$StudyCardsTableFilterComposer,
      $$StudyCardsTableOrderingComposer,
      $$StudyCardsTableAnnotationComposer,
      $$StudyCardsTableCreateCompanionBuilder,
      $$StudyCardsTableUpdateCompanionBuilder,
      (
        StudyCardRow,
        BaseReferences<_$StudyDatabase, $StudyCardsTable, StudyCardRow>,
      ),
      StudyCardRow,
      PrefetchHooks Function()
    >;
typedef $$SrsStatesTableCreateCompanionBuilder =
    SrsStatesCompanion Function({
      required String environmentId,
      required String userId,
      required String cardId,
      required double ease,
      required int intervalDays,
      required int reps,
      required int lapses,
      required String phase,
      required int dueAt,
      Value<int?> lastReviewedAt,
      required int revision,
      Value<int> rowid,
    });
typedef $$SrsStatesTableUpdateCompanionBuilder =
    SrsStatesCompanion Function({
      Value<String> environmentId,
      Value<String> userId,
      Value<String> cardId,
      Value<double> ease,
      Value<int> intervalDays,
      Value<int> reps,
      Value<int> lapses,
      Value<String> phase,
      Value<int> dueAt,
      Value<int?> lastReviewedAt,
      Value<int> revision,
      Value<int> rowid,
    });

class $$SrsStatesTableFilterComposer
    extends Composer<_$StudyDatabase, $SrsStatesTable> {
  $$SrsStatesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cardId => $composableBuilder(
    column: $table.cardId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get ease => $composableBuilder(
    column: $table.ease,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get intervalDays => $composableBuilder(
    column: $table.intervalDays,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get reps => $composableBuilder(
    column: $table.reps,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lapses => $composableBuilder(
    column: $table.lapses,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get phase => $composableBuilder(
    column: $table.phase,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dueAt => $composableBuilder(
    column: $table.dueAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastReviewedAt => $composableBuilder(
    column: $table.lastReviewedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SrsStatesTableOrderingComposer
    extends Composer<_$StudyDatabase, $SrsStatesTable> {
  $$SrsStatesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cardId => $composableBuilder(
    column: $table.cardId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get ease => $composableBuilder(
    column: $table.ease,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get intervalDays => $composableBuilder(
    column: $table.intervalDays,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get reps => $composableBuilder(
    column: $table.reps,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lapses => $composableBuilder(
    column: $table.lapses,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get phase => $composableBuilder(
    column: $table.phase,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dueAt => $composableBuilder(
    column: $table.dueAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastReviewedAt => $composableBuilder(
    column: $table.lastReviewedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SrsStatesTableAnnotationComposer
    extends Composer<_$StudyDatabase, $SrsStatesTable> {
  $$SrsStatesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get cardId =>
      $composableBuilder(column: $table.cardId, builder: (column) => column);

  GeneratedColumn<double> get ease =>
      $composableBuilder(column: $table.ease, builder: (column) => column);

  GeneratedColumn<int> get intervalDays => $composableBuilder(
    column: $table.intervalDays,
    builder: (column) => column,
  );

  GeneratedColumn<int> get reps =>
      $composableBuilder(column: $table.reps, builder: (column) => column);

  GeneratedColumn<int> get lapses =>
      $composableBuilder(column: $table.lapses, builder: (column) => column);

  GeneratedColumn<String> get phase =>
      $composableBuilder(column: $table.phase, builder: (column) => column);

  GeneratedColumn<int> get dueAt =>
      $composableBuilder(column: $table.dueAt, builder: (column) => column);

  GeneratedColumn<int> get lastReviewedAt => $composableBuilder(
    column: $table.lastReviewedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);
}

class $$SrsStatesTableTableManager
    extends
        RootTableManager<
          _$StudyDatabase,
          $SrsStatesTable,
          SrsStateRow,
          $$SrsStatesTableFilterComposer,
          $$SrsStatesTableOrderingComposer,
          $$SrsStatesTableAnnotationComposer,
          $$SrsStatesTableCreateCompanionBuilder,
          $$SrsStatesTableUpdateCompanionBuilder,
          (
            SrsStateRow,
            BaseReferences<_$StudyDatabase, $SrsStatesTable, SrsStateRow>,
          ),
          SrsStateRow,
          PrefetchHooks Function()
        > {
  $$SrsStatesTableTableManager(_$StudyDatabase db, $SrsStatesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SrsStatesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SrsStatesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SrsStatesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> environmentId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> cardId = const Value.absent(),
                Value<double> ease = const Value.absent(),
                Value<int> intervalDays = const Value.absent(),
                Value<int> reps = const Value.absent(),
                Value<int> lapses = const Value.absent(),
                Value<String> phase = const Value.absent(),
                Value<int> dueAt = const Value.absent(),
                Value<int?> lastReviewedAt = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SrsStatesCompanion(
                environmentId: environmentId,
                userId: userId,
                cardId: cardId,
                ease: ease,
                intervalDays: intervalDays,
                reps: reps,
                lapses: lapses,
                phase: phase,
                dueAt: dueAt,
                lastReviewedAt: lastReviewedAt,
                revision: revision,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String environmentId,
                required String userId,
                required String cardId,
                required double ease,
                required int intervalDays,
                required int reps,
                required int lapses,
                required String phase,
                required int dueAt,
                Value<int?> lastReviewedAt = const Value.absent(),
                required int revision,
                Value<int> rowid = const Value.absent(),
              }) => SrsStatesCompanion.insert(
                environmentId: environmentId,
                userId: userId,
                cardId: cardId,
                ease: ease,
                intervalDays: intervalDays,
                reps: reps,
                lapses: lapses,
                phase: phase,
                dueAt: dueAt,
                lastReviewedAt: lastReviewedAt,
                revision: revision,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SrsStatesTableProcessedTableManager =
    ProcessedTableManager<
      _$StudyDatabase,
      $SrsStatesTable,
      SrsStateRow,
      $$SrsStatesTableFilterComposer,
      $$SrsStatesTableOrderingComposer,
      $$SrsStatesTableAnnotationComposer,
      $$SrsStatesTableCreateCompanionBuilder,
      $$SrsStatesTableUpdateCompanionBuilder,
      (
        SrsStateRow,
        BaseReferences<_$StudyDatabase, $SrsStatesTable, SrsStateRow>,
      ),
      SrsStateRow,
      PrefetchHooks Function()
    >;
typedef $$StudySessionsTableCreateCompanionBuilder =
    StudySessionsCompanion Function({
      required String environmentId,
      required String userId,
      required String id,
      Value<String?> subjectId,
      Value<String?> lessonId,
      Value<bool> practiceOnly,
      required String queueJson,
      required int cursor,
      required int reviewedCount,
      required int againCount,
      required String phase,
      required int createdAt,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$StudySessionsTableUpdateCompanionBuilder =
    StudySessionsCompanion Function({
      Value<String> environmentId,
      Value<String> userId,
      Value<String> id,
      Value<String?> subjectId,
      Value<String?> lessonId,
      Value<bool> practiceOnly,
      Value<String> queueJson,
      Value<int> cursor,
      Value<int> reviewedCount,
      Value<int> againCount,
      Value<String> phase,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int> rowid,
    });

class $$StudySessionsTableFilterComposer
    extends Composer<_$StudyDatabase, $StudySessionsTable> {
  $$StudySessionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subjectId => $composableBuilder(
    column: $table.subjectId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lessonId => $composableBuilder(
    column: $table.lessonId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get practiceOnly => $composableBuilder(
    column: $table.practiceOnly,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get queueJson => $composableBuilder(
    column: $table.queueJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get cursor => $composableBuilder(
    column: $table.cursor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get reviewedCount => $composableBuilder(
    column: $table.reviewedCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get againCount => $composableBuilder(
    column: $table.againCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get phase => $composableBuilder(
    column: $table.phase,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StudySessionsTableOrderingComposer
    extends Composer<_$StudyDatabase, $StudySessionsTable> {
  $$StudySessionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subjectId => $composableBuilder(
    column: $table.subjectId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lessonId => $composableBuilder(
    column: $table.lessonId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get practiceOnly => $composableBuilder(
    column: $table.practiceOnly,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get queueJson => $composableBuilder(
    column: $table.queueJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get cursor => $composableBuilder(
    column: $table.cursor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get reviewedCount => $composableBuilder(
    column: $table.reviewedCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get againCount => $composableBuilder(
    column: $table.againCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get phase => $composableBuilder(
    column: $table.phase,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StudySessionsTableAnnotationComposer
    extends Composer<_$StudyDatabase, $StudySessionsTable> {
  $$StudySessionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get subjectId =>
      $composableBuilder(column: $table.subjectId, builder: (column) => column);

  GeneratedColumn<String> get lessonId =>
      $composableBuilder(column: $table.lessonId, builder: (column) => column);

  GeneratedColumn<bool> get practiceOnly => $composableBuilder(
    column: $table.practiceOnly,
    builder: (column) => column,
  );

  GeneratedColumn<String> get queueJson =>
      $composableBuilder(column: $table.queueJson, builder: (column) => column);

  GeneratedColumn<int> get cursor =>
      $composableBuilder(column: $table.cursor, builder: (column) => column);

  GeneratedColumn<int> get reviewedCount => $composableBuilder(
    column: $table.reviewedCount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get againCount => $composableBuilder(
    column: $table.againCount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get phase =>
      $composableBuilder(column: $table.phase, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$StudySessionsTableTableManager
    extends
        RootTableManager<
          _$StudyDatabase,
          $StudySessionsTable,
          StudySessionRow,
          $$StudySessionsTableFilterComposer,
          $$StudySessionsTableOrderingComposer,
          $$StudySessionsTableAnnotationComposer,
          $$StudySessionsTableCreateCompanionBuilder,
          $$StudySessionsTableUpdateCompanionBuilder,
          (
            StudySessionRow,
            BaseReferences<
              _$StudyDatabase,
              $StudySessionsTable,
              StudySessionRow
            >,
          ),
          StudySessionRow,
          PrefetchHooks Function()
        > {
  $$StudySessionsTableTableManager(
    _$StudyDatabase db,
    $StudySessionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StudySessionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StudySessionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StudySessionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> environmentId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> id = const Value.absent(),
                Value<String?> subjectId = const Value.absent(),
                Value<String?> lessonId = const Value.absent(),
                Value<bool> practiceOnly = const Value.absent(),
                Value<String> queueJson = const Value.absent(),
                Value<int> cursor = const Value.absent(),
                Value<int> reviewedCount = const Value.absent(),
                Value<int> againCount = const Value.absent(),
                Value<String> phase = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StudySessionsCompanion(
                environmentId: environmentId,
                userId: userId,
                id: id,
                subjectId: subjectId,
                lessonId: lessonId,
                practiceOnly: practiceOnly,
                queueJson: queueJson,
                cursor: cursor,
                reviewedCount: reviewedCount,
                againCount: againCount,
                phase: phase,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String environmentId,
                required String userId,
                required String id,
                Value<String?> subjectId = const Value.absent(),
                Value<String?> lessonId = const Value.absent(),
                Value<bool> practiceOnly = const Value.absent(),
                required String queueJson,
                required int cursor,
                required int reviewedCount,
                required int againCount,
                required String phase,
                required int createdAt,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => StudySessionsCompanion.insert(
                environmentId: environmentId,
                userId: userId,
                id: id,
                subjectId: subjectId,
                lessonId: lessonId,
                practiceOnly: practiceOnly,
                queueJson: queueJson,
                cursor: cursor,
                reviewedCount: reviewedCount,
                againCount: againCount,
                phase: phase,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$StudySessionsTableProcessedTableManager =
    ProcessedTableManager<
      _$StudyDatabase,
      $StudySessionsTable,
      StudySessionRow,
      $$StudySessionsTableFilterComposer,
      $$StudySessionsTableOrderingComposer,
      $$StudySessionsTableAnnotationComposer,
      $$StudySessionsTableCreateCompanionBuilder,
      $$StudySessionsTableUpdateCompanionBuilder,
      (
        StudySessionRow,
        BaseReferences<_$StudyDatabase, $StudySessionsTable, StudySessionRow>,
      ),
      StudySessionRow,
      PrefetchHooks Function()
    >;
typedef $$RatingEventsTableCreateCompanionBuilder =
    RatingEventsCompanion Function({
      required String environmentId,
      required String userId,
      required String eventId,
      required String sessionId,
      required String cardId,
      required int expectedRevision,
      required String grade,
      required int appliedAt,
      required double resultEase,
      required int resultIntervalDays,
      required int resultReps,
      required int resultLapses,
      required String resultPhase,
      required int resultDueAt,
      Value<int> rowid,
    });
typedef $$RatingEventsTableUpdateCompanionBuilder =
    RatingEventsCompanion Function({
      Value<String> environmentId,
      Value<String> userId,
      Value<String> eventId,
      Value<String> sessionId,
      Value<String> cardId,
      Value<int> expectedRevision,
      Value<String> grade,
      Value<int> appliedAt,
      Value<double> resultEase,
      Value<int> resultIntervalDays,
      Value<int> resultReps,
      Value<int> resultLapses,
      Value<String> resultPhase,
      Value<int> resultDueAt,
      Value<int> rowid,
    });

class $$RatingEventsTableFilterComposer
    extends Composer<_$StudyDatabase, $RatingEventsTable> {
  $$RatingEventsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get eventId => $composableBuilder(
    column: $table.eventId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sessionId => $composableBuilder(
    column: $table.sessionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cardId => $composableBuilder(
    column: $table.cardId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get expectedRevision => $composableBuilder(
    column: $table.expectedRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get grade => $composableBuilder(
    column: $table.grade,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get appliedAt => $composableBuilder(
    column: $table.appliedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get resultEase => $composableBuilder(
    column: $table.resultEase,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get resultIntervalDays => $composableBuilder(
    column: $table.resultIntervalDays,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get resultReps => $composableBuilder(
    column: $table.resultReps,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get resultLapses => $composableBuilder(
    column: $table.resultLapses,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get resultPhase => $composableBuilder(
    column: $table.resultPhase,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get resultDueAt => $composableBuilder(
    column: $table.resultDueAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$RatingEventsTableOrderingComposer
    extends Composer<_$StudyDatabase, $RatingEventsTable> {
  $$RatingEventsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get eventId => $composableBuilder(
    column: $table.eventId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sessionId => $composableBuilder(
    column: $table.sessionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cardId => $composableBuilder(
    column: $table.cardId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get expectedRevision => $composableBuilder(
    column: $table.expectedRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get grade => $composableBuilder(
    column: $table.grade,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get appliedAt => $composableBuilder(
    column: $table.appliedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get resultEase => $composableBuilder(
    column: $table.resultEase,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get resultIntervalDays => $composableBuilder(
    column: $table.resultIntervalDays,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get resultReps => $composableBuilder(
    column: $table.resultReps,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get resultLapses => $composableBuilder(
    column: $table.resultLapses,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get resultPhase => $composableBuilder(
    column: $table.resultPhase,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get resultDueAt => $composableBuilder(
    column: $table.resultDueAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$RatingEventsTableAnnotationComposer
    extends Composer<_$StudyDatabase, $RatingEventsTable> {
  $$RatingEventsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get eventId =>
      $composableBuilder(column: $table.eventId, builder: (column) => column);

  GeneratedColumn<String> get sessionId =>
      $composableBuilder(column: $table.sessionId, builder: (column) => column);

  GeneratedColumn<String> get cardId =>
      $composableBuilder(column: $table.cardId, builder: (column) => column);

  GeneratedColumn<int> get expectedRevision => $composableBuilder(
    column: $table.expectedRevision,
    builder: (column) => column,
  );

  GeneratedColumn<String> get grade =>
      $composableBuilder(column: $table.grade, builder: (column) => column);

  GeneratedColumn<int> get appliedAt =>
      $composableBuilder(column: $table.appliedAt, builder: (column) => column);

  GeneratedColumn<double> get resultEase => $composableBuilder(
    column: $table.resultEase,
    builder: (column) => column,
  );

  GeneratedColumn<int> get resultIntervalDays => $composableBuilder(
    column: $table.resultIntervalDays,
    builder: (column) => column,
  );

  GeneratedColumn<int> get resultReps => $composableBuilder(
    column: $table.resultReps,
    builder: (column) => column,
  );

  GeneratedColumn<int> get resultLapses => $composableBuilder(
    column: $table.resultLapses,
    builder: (column) => column,
  );

  GeneratedColumn<String> get resultPhase => $composableBuilder(
    column: $table.resultPhase,
    builder: (column) => column,
  );

  GeneratedColumn<int> get resultDueAt => $composableBuilder(
    column: $table.resultDueAt,
    builder: (column) => column,
  );
}

class $$RatingEventsTableTableManager
    extends
        RootTableManager<
          _$StudyDatabase,
          $RatingEventsTable,
          RatingEventRow,
          $$RatingEventsTableFilterComposer,
          $$RatingEventsTableOrderingComposer,
          $$RatingEventsTableAnnotationComposer,
          $$RatingEventsTableCreateCompanionBuilder,
          $$RatingEventsTableUpdateCompanionBuilder,
          (
            RatingEventRow,
            BaseReferences<_$StudyDatabase, $RatingEventsTable, RatingEventRow>,
          ),
          RatingEventRow,
          PrefetchHooks Function()
        > {
  $$RatingEventsTableTableManager(_$StudyDatabase db, $RatingEventsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RatingEventsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RatingEventsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RatingEventsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> environmentId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> eventId = const Value.absent(),
                Value<String> sessionId = const Value.absent(),
                Value<String> cardId = const Value.absent(),
                Value<int> expectedRevision = const Value.absent(),
                Value<String> grade = const Value.absent(),
                Value<int> appliedAt = const Value.absent(),
                Value<double> resultEase = const Value.absent(),
                Value<int> resultIntervalDays = const Value.absent(),
                Value<int> resultReps = const Value.absent(),
                Value<int> resultLapses = const Value.absent(),
                Value<String> resultPhase = const Value.absent(),
                Value<int> resultDueAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RatingEventsCompanion(
                environmentId: environmentId,
                userId: userId,
                eventId: eventId,
                sessionId: sessionId,
                cardId: cardId,
                expectedRevision: expectedRevision,
                grade: grade,
                appliedAt: appliedAt,
                resultEase: resultEase,
                resultIntervalDays: resultIntervalDays,
                resultReps: resultReps,
                resultLapses: resultLapses,
                resultPhase: resultPhase,
                resultDueAt: resultDueAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String environmentId,
                required String userId,
                required String eventId,
                required String sessionId,
                required String cardId,
                required int expectedRevision,
                required String grade,
                required int appliedAt,
                required double resultEase,
                required int resultIntervalDays,
                required int resultReps,
                required int resultLapses,
                required String resultPhase,
                required int resultDueAt,
                Value<int> rowid = const Value.absent(),
              }) => RatingEventsCompanion.insert(
                environmentId: environmentId,
                userId: userId,
                eventId: eventId,
                sessionId: sessionId,
                cardId: cardId,
                expectedRevision: expectedRevision,
                grade: grade,
                appliedAt: appliedAt,
                resultEase: resultEase,
                resultIntervalDays: resultIntervalDays,
                resultReps: resultReps,
                resultLapses: resultLapses,
                resultPhase: resultPhase,
                resultDueAt: resultDueAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$RatingEventsTableProcessedTableManager =
    ProcessedTableManager<
      _$StudyDatabase,
      $RatingEventsTable,
      RatingEventRow,
      $$RatingEventsTableFilterComposer,
      $$RatingEventsTableOrderingComposer,
      $$RatingEventsTableAnnotationComposer,
      $$RatingEventsTableCreateCompanionBuilder,
      $$RatingEventsTableUpdateCompanionBuilder,
      (
        RatingEventRow,
        BaseReferences<_$StudyDatabase, $RatingEventsTable, RatingEventRow>,
      ),
      RatingEventRow,
      PrefetchHooks Function()
    >;
typedef $$TutorMessagesTableCreateCompanionBuilder =
    TutorMessagesCompanion Function({
      required String environmentId,
      required String userId,
      required String id,
      required String subjectId,
      Value<String?> pinnedLessonId,
      required String role,
      required String body,
      required String citationsJson,
      required String delivery,
      Value<String?> operationKey,
      required int createdAt,
      Value<int> rowid,
    });
typedef $$TutorMessagesTableUpdateCompanionBuilder =
    TutorMessagesCompanion Function({
      Value<String> environmentId,
      Value<String> userId,
      Value<String> id,
      Value<String> subjectId,
      Value<String?> pinnedLessonId,
      Value<String> role,
      Value<String> body,
      Value<String> citationsJson,
      Value<String> delivery,
      Value<String?> operationKey,
      Value<int> createdAt,
      Value<int> rowid,
    });

class $$TutorMessagesTableFilterComposer
    extends Composer<_$StudyDatabase, $TutorMessagesTable> {
  $$TutorMessagesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subjectId => $composableBuilder(
    column: $table.subjectId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pinnedLessonId => $composableBuilder(
    column: $table.pinnedLessonId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get citationsJson => $composableBuilder(
    column: $table.citationsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get delivery => $composableBuilder(
    column: $table.delivery,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get operationKey => $composableBuilder(
    column: $table.operationKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TutorMessagesTableOrderingComposer
    extends Composer<_$StudyDatabase, $TutorMessagesTable> {
  $$TutorMessagesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subjectId => $composableBuilder(
    column: $table.subjectId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pinnedLessonId => $composableBuilder(
    column: $table.pinnedLessonId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get citationsJson => $composableBuilder(
    column: $table.citationsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get delivery => $composableBuilder(
    column: $table.delivery,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get operationKey => $composableBuilder(
    column: $table.operationKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TutorMessagesTableAnnotationComposer
    extends Composer<_$StudyDatabase, $TutorMessagesTable> {
  $$TutorMessagesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get subjectId =>
      $composableBuilder(column: $table.subjectId, builder: (column) => column);

  GeneratedColumn<String> get pinnedLessonId => $composableBuilder(
    column: $table.pinnedLessonId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<String> get citationsJson => $composableBuilder(
    column: $table.citationsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get delivery =>
      $composableBuilder(column: $table.delivery, builder: (column) => column);

  GeneratedColumn<String> get operationKey => $composableBuilder(
    column: $table.operationKey,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$TutorMessagesTableTableManager
    extends
        RootTableManager<
          _$StudyDatabase,
          $TutorMessagesTable,
          TutorMessageRow,
          $$TutorMessagesTableFilterComposer,
          $$TutorMessagesTableOrderingComposer,
          $$TutorMessagesTableAnnotationComposer,
          $$TutorMessagesTableCreateCompanionBuilder,
          $$TutorMessagesTableUpdateCompanionBuilder,
          (
            TutorMessageRow,
            BaseReferences<
              _$StudyDatabase,
              $TutorMessagesTable,
              TutorMessageRow
            >,
          ),
          TutorMessageRow,
          PrefetchHooks Function()
        > {
  $$TutorMessagesTableTableManager(
    _$StudyDatabase db,
    $TutorMessagesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TutorMessagesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TutorMessagesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TutorMessagesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> environmentId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> id = const Value.absent(),
                Value<String> subjectId = const Value.absent(),
                Value<String?> pinnedLessonId = const Value.absent(),
                Value<String> role = const Value.absent(),
                Value<String> body = const Value.absent(),
                Value<String> citationsJson = const Value.absent(),
                Value<String> delivery = const Value.absent(),
                Value<String?> operationKey = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TutorMessagesCompanion(
                environmentId: environmentId,
                userId: userId,
                id: id,
                subjectId: subjectId,
                pinnedLessonId: pinnedLessonId,
                role: role,
                body: body,
                citationsJson: citationsJson,
                delivery: delivery,
                operationKey: operationKey,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String environmentId,
                required String userId,
                required String id,
                required String subjectId,
                Value<String?> pinnedLessonId = const Value.absent(),
                required String role,
                required String body,
                required String citationsJson,
                required String delivery,
                Value<String?> operationKey = const Value.absent(),
                required int createdAt,
                Value<int> rowid = const Value.absent(),
              }) => TutorMessagesCompanion.insert(
                environmentId: environmentId,
                userId: userId,
                id: id,
                subjectId: subjectId,
                pinnedLessonId: pinnedLessonId,
                role: role,
                body: body,
                citationsJson: citationsJson,
                delivery: delivery,
                operationKey: operationKey,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TutorMessagesTableProcessedTableManager =
    ProcessedTableManager<
      _$StudyDatabase,
      $TutorMessagesTable,
      TutorMessageRow,
      $$TutorMessagesTableFilterComposer,
      $$TutorMessagesTableOrderingComposer,
      $$TutorMessagesTableAnnotationComposer,
      $$TutorMessagesTableCreateCompanionBuilder,
      $$TutorMessagesTableUpdateCompanionBuilder,
      (
        TutorMessageRow,
        BaseReferences<_$StudyDatabase, $TutorMessagesTable, TutorMessageRow>,
      ),
      TutorMessageRow,
      PrefetchHooks Function()
    >;
typedef $$PendingAiOperationsTableCreateCompanionBuilder =
    PendingAiOperationsCompanion Function({
      required String environmentId,
      required String userId,
      required String operationKey,
      required String feature,
      required String requestJson,
      Value<String?> quoteReference,
      required String status,
      Value<String?> serverOperationId,
      Value<String?> serverResultId,
      required int createdAt,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$PendingAiOperationsTableUpdateCompanionBuilder =
    PendingAiOperationsCompanion Function({
      Value<String> environmentId,
      Value<String> userId,
      Value<String> operationKey,
      Value<String> feature,
      Value<String> requestJson,
      Value<String?> quoteReference,
      Value<String> status,
      Value<String?> serverOperationId,
      Value<String?> serverResultId,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int> rowid,
    });

class $$PendingAiOperationsTableFilterComposer
    extends Composer<_$StudyDatabase, $PendingAiOperationsTable> {
  $$PendingAiOperationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get operationKey => $composableBuilder(
    column: $table.operationKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get feature => $composableBuilder(
    column: $table.feature,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get requestJson => $composableBuilder(
    column: $table.requestJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get quoteReference => $composableBuilder(
    column: $table.quoteReference,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serverOperationId => $composableBuilder(
    column: $table.serverOperationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serverResultId => $composableBuilder(
    column: $table.serverResultId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PendingAiOperationsTableOrderingComposer
    extends Composer<_$StudyDatabase, $PendingAiOperationsTable> {
  $$PendingAiOperationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get operationKey => $composableBuilder(
    column: $table.operationKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get feature => $composableBuilder(
    column: $table.feature,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get requestJson => $composableBuilder(
    column: $table.requestJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get quoteReference => $composableBuilder(
    column: $table.quoteReference,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serverOperationId => $composableBuilder(
    column: $table.serverOperationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serverResultId => $composableBuilder(
    column: $table.serverResultId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PendingAiOperationsTableAnnotationComposer
    extends Composer<_$StudyDatabase, $PendingAiOperationsTable> {
  $$PendingAiOperationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get operationKey => $composableBuilder(
    column: $table.operationKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get feature =>
      $composableBuilder(column: $table.feature, builder: (column) => column);

  GeneratedColumn<String> get requestJson => $composableBuilder(
    column: $table.requestJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get quoteReference => $composableBuilder(
    column: $table.quoteReference,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get serverOperationId => $composableBuilder(
    column: $table.serverOperationId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get serverResultId => $composableBuilder(
    column: $table.serverResultId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$PendingAiOperationsTableTableManager
    extends
        RootTableManager<
          _$StudyDatabase,
          $PendingAiOperationsTable,
          PendingAiOperationRow,
          $$PendingAiOperationsTableFilterComposer,
          $$PendingAiOperationsTableOrderingComposer,
          $$PendingAiOperationsTableAnnotationComposer,
          $$PendingAiOperationsTableCreateCompanionBuilder,
          $$PendingAiOperationsTableUpdateCompanionBuilder,
          (
            PendingAiOperationRow,
            BaseReferences<
              _$StudyDatabase,
              $PendingAiOperationsTable,
              PendingAiOperationRow
            >,
          ),
          PendingAiOperationRow,
          PrefetchHooks Function()
        > {
  $$PendingAiOperationsTableTableManager(
    _$StudyDatabase db,
    $PendingAiOperationsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PendingAiOperationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PendingAiOperationsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$PendingAiOperationsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> environmentId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> operationKey = const Value.absent(),
                Value<String> feature = const Value.absent(),
                Value<String> requestJson = const Value.absent(),
                Value<String?> quoteReference = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> serverOperationId = const Value.absent(),
                Value<String?> serverResultId = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PendingAiOperationsCompanion(
                environmentId: environmentId,
                userId: userId,
                operationKey: operationKey,
                feature: feature,
                requestJson: requestJson,
                quoteReference: quoteReference,
                status: status,
                serverOperationId: serverOperationId,
                serverResultId: serverResultId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String environmentId,
                required String userId,
                required String operationKey,
                required String feature,
                required String requestJson,
                Value<String?> quoteReference = const Value.absent(),
                required String status,
                Value<String?> serverOperationId = const Value.absent(),
                Value<String?> serverResultId = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => PendingAiOperationsCompanion.insert(
                environmentId: environmentId,
                userId: userId,
                operationKey: operationKey,
                feature: feature,
                requestJson: requestJson,
                quoteReference: quoteReference,
                status: status,
                serverOperationId: serverOperationId,
                serverResultId: serverResultId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PendingAiOperationsTableProcessedTableManager =
    ProcessedTableManager<
      _$StudyDatabase,
      $PendingAiOperationsTable,
      PendingAiOperationRow,
      $$PendingAiOperationsTableFilterComposer,
      $$PendingAiOperationsTableOrderingComposer,
      $$PendingAiOperationsTableAnnotationComposer,
      $$PendingAiOperationsTableCreateCompanionBuilder,
      $$PendingAiOperationsTableUpdateCompanionBuilder,
      (
        PendingAiOperationRow,
        BaseReferences<
          _$StudyDatabase,
          $PendingAiOperationsTable,
          PendingAiOperationRow
        >,
      ),
      PendingAiOperationRow,
      PrefetchHooks Function()
    >;
typedef $$AppliedAiResultsTableCreateCompanionBuilder =
    AppliedAiResultsCompanion Function({
      required String environmentId,
      required String userId,
      required String feature,
      required String serverResultId,
      required String state,
      required int appliedAt,
      Value<int> rowid,
    });
typedef $$AppliedAiResultsTableUpdateCompanionBuilder =
    AppliedAiResultsCompanion Function({
      Value<String> environmentId,
      Value<String> userId,
      Value<String> feature,
      Value<String> serverResultId,
      Value<String> state,
      Value<int> appliedAt,
      Value<int> rowid,
    });

class $$AppliedAiResultsTableFilterComposer
    extends Composer<_$StudyDatabase, $AppliedAiResultsTable> {
  $$AppliedAiResultsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get feature => $composableBuilder(
    column: $table.feature,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serverResultId => $composableBuilder(
    column: $table.serverResultId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get appliedAt => $composableBuilder(
    column: $table.appliedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AppliedAiResultsTableOrderingComposer
    extends Composer<_$StudyDatabase, $AppliedAiResultsTable> {
  $$AppliedAiResultsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get feature => $composableBuilder(
    column: $table.feature,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serverResultId => $composableBuilder(
    column: $table.serverResultId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get appliedAt => $composableBuilder(
    column: $table.appliedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AppliedAiResultsTableAnnotationComposer
    extends Composer<_$StudyDatabase, $AppliedAiResultsTable> {
  $$AppliedAiResultsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get feature =>
      $composableBuilder(column: $table.feature, builder: (column) => column);

  GeneratedColumn<String> get serverResultId => $composableBuilder(
    column: $table.serverResultId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<int> get appliedAt =>
      $composableBuilder(column: $table.appliedAt, builder: (column) => column);
}

class $$AppliedAiResultsTableTableManager
    extends
        RootTableManager<
          _$StudyDatabase,
          $AppliedAiResultsTable,
          AppliedAiResultRow,
          $$AppliedAiResultsTableFilterComposer,
          $$AppliedAiResultsTableOrderingComposer,
          $$AppliedAiResultsTableAnnotationComposer,
          $$AppliedAiResultsTableCreateCompanionBuilder,
          $$AppliedAiResultsTableUpdateCompanionBuilder,
          (
            AppliedAiResultRow,
            BaseReferences<
              _$StudyDatabase,
              $AppliedAiResultsTable,
              AppliedAiResultRow
            >,
          ),
          AppliedAiResultRow,
          PrefetchHooks Function()
        > {
  $$AppliedAiResultsTableTableManager(
    _$StudyDatabase db,
    $AppliedAiResultsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AppliedAiResultsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AppliedAiResultsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AppliedAiResultsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> environmentId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> feature = const Value.absent(),
                Value<String> serverResultId = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<int> appliedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AppliedAiResultsCompanion(
                environmentId: environmentId,
                userId: userId,
                feature: feature,
                serverResultId: serverResultId,
                state: state,
                appliedAt: appliedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String environmentId,
                required String userId,
                required String feature,
                required String serverResultId,
                required String state,
                required int appliedAt,
                Value<int> rowid = const Value.absent(),
              }) => AppliedAiResultsCompanion.insert(
                environmentId: environmentId,
                userId: userId,
                feature: feature,
                serverResultId: serverResultId,
                state: state,
                appliedAt: appliedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AppliedAiResultsTableProcessedTableManager =
    ProcessedTableManager<
      _$StudyDatabase,
      $AppliedAiResultsTable,
      AppliedAiResultRow,
      $$AppliedAiResultsTableFilterComposer,
      $$AppliedAiResultsTableOrderingComposer,
      $$AppliedAiResultsTableAnnotationComposer,
      $$AppliedAiResultsTableCreateCompanionBuilder,
      $$AppliedAiResultsTableUpdateCompanionBuilder,
      (
        AppliedAiResultRow,
        BaseReferences<
          _$StudyDatabase,
          $AppliedAiResultsTable,
          AppliedAiResultRow
        >,
      ),
      AppliedAiResultRow,
      PrefetchHooks Function()
    >;
typedef $$StudyLibraryMetaTableCreateCompanionBuilder =
    StudyLibraryMetaCompanion Function({
      required String environmentId,
      required String userId,
      required int revision,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$StudyLibraryMetaTableUpdateCompanionBuilder =
    StudyLibraryMetaCompanion Function({
      Value<String> environmentId,
      Value<String> userId,
      Value<int> revision,
      Value<int> updatedAt,
      Value<int> rowid,
    });

class $$StudyLibraryMetaTableFilterComposer
    extends Composer<_$StudyDatabase, $StudyLibraryMetaTable> {
  $$StudyLibraryMetaTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StudyLibraryMetaTableOrderingComposer
    extends Composer<_$StudyDatabase, $StudyLibraryMetaTable> {
  $$StudyLibraryMetaTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StudyLibraryMetaTableAnnotationComposer
    extends Composer<_$StudyDatabase, $StudyLibraryMetaTable> {
  $$StudyLibraryMetaTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$StudyLibraryMetaTableTableManager
    extends
        RootTableManager<
          _$StudyDatabase,
          $StudyLibraryMetaTable,
          StudyLibraryMetaRow,
          $$StudyLibraryMetaTableFilterComposer,
          $$StudyLibraryMetaTableOrderingComposer,
          $$StudyLibraryMetaTableAnnotationComposer,
          $$StudyLibraryMetaTableCreateCompanionBuilder,
          $$StudyLibraryMetaTableUpdateCompanionBuilder,
          (
            StudyLibraryMetaRow,
            BaseReferences<
              _$StudyDatabase,
              $StudyLibraryMetaTable,
              StudyLibraryMetaRow
            >,
          ),
          StudyLibraryMetaRow,
          PrefetchHooks Function()
        > {
  $$StudyLibraryMetaTableTableManager(
    _$StudyDatabase db,
    $StudyLibraryMetaTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StudyLibraryMetaTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StudyLibraryMetaTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StudyLibraryMetaTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> environmentId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StudyLibraryMetaCompanion(
                environmentId: environmentId,
                userId: userId,
                revision: revision,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String environmentId,
                required String userId,
                required int revision,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => StudyLibraryMetaCompanion.insert(
                environmentId: environmentId,
                userId: userId,
                revision: revision,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$StudyLibraryMetaTableProcessedTableManager =
    ProcessedTableManager<
      _$StudyDatabase,
      $StudyLibraryMetaTable,
      StudyLibraryMetaRow,
      $$StudyLibraryMetaTableFilterComposer,
      $$StudyLibraryMetaTableOrderingComposer,
      $$StudyLibraryMetaTableAnnotationComposer,
      $$StudyLibraryMetaTableCreateCompanionBuilder,
      $$StudyLibraryMetaTableUpdateCompanionBuilder,
      (
        StudyLibraryMetaRow,
        BaseReferences<
          _$StudyDatabase,
          $StudyLibraryMetaTable,
          StudyLibraryMetaRow
        >,
      ),
      StudyLibraryMetaRow,
      PrefetchHooks Function()
    >;
typedef $$StudyDownloadsTableCreateCompanionBuilder =
    StudyDownloadsCompanion Function({
      required String environmentId,
      required String userId,
      required String subjectId,
      required String releaseId,
      required String assetId,
      required String kind,
      required String mime,
      required String sha256,
      required int bytes,
      required String path,
      required int downloadedAt,
      Value<int> rowid,
    });
typedef $$StudyDownloadsTableUpdateCompanionBuilder =
    StudyDownloadsCompanion Function({
      Value<String> environmentId,
      Value<String> userId,
      Value<String> subjectId,
      Value<String> releaseId,
      Value<String> assetId,
      Value<String> kind,
      Value<String> mime,
      Value<String> sha256,
      Value<int> bytes,
      Value<String> path,
      Value<int> downloadedAt,
      Value<int> rowid,
    });

class $$StudyDownloadsTableFilterComposer
    extends Composer<_$StudyDatabase, $StudyDownloadsTable> {
  $$StudyDownloadsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subjectId => $composableBuilder(
    column: $table.subjectId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get releaseId => $composableBuilder(
    column: $table.releaseId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get assetId => $composableBuilder(
    column: $table.assetId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mime => $composableBuilder(
    column: $table.mime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sha256 => $composableBuilder(
    column: $table.sha256,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get bytes => $composableBuilder(
    column: $table.bytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get downloadedAt => $composableBuilder(
    column: $table.downloadedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StudyDownloadsTableOrderingComposer
    extends Composer<_$StudyDatabase, $StudyDownloadsTable> {
  $$StudyDownloadsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subjectId => $composableBuilder(
    column: $table.subjectId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get releaseId => $composableBuilder(
    column: $table.releaseId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get assetId => $composableBuilder(
    column: $table.assetId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mime => $composableBuilder(
    column: $table.mime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sha256 => $composableBuilder(
    column: $table.sha256,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bytes => $composableBuilder(
    column: $table.bytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get downloadedAt => $composableBuilder(
    column: $table.downloadedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StudyDownloadsTableAnnotationComposer
    extends Composer<_$StudyDatabase, $StudyDownloadsTable> {
  $$StudyDownloadsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get subjectId =>
      $composableBuilder(column: $table.subjectId, builder: (column) => column);

  GeneratedColumn<String> get releaseId =>
      $composableBuilder(column: $table.releaseId, builder: (column) => column);

  GeneratedColumn<String> get assetId =>
      $composableBuilder(column: $table.assetId, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get mime =>
      $composableBuilder(column: $table.mime, builder: (column) => column);

  GeneratedColumn<String> get sha256 =>
      $composableBuilder(column: $table.sha256, builder: (column) => column);

  GeneratedColumn<int> get bytes =>
      $composableBuilder(column: $table.bytes, builder: (column) => column);

  GeneratedColumn<String> get path =>
      $composableBuilder(column: $table.path, builder: (column) => column);

  GeneratedColumn<int> get downloadedAt => $composableBuilder(
    column: $table.downloadedAt,
    builder: (column) => column,
  );
}

class $$StudyDownloadsTableTableManager
    extends
        RootTableManager<
          _$StudyDatabase,
          $StudyDownloadsTable,
          StudyDownloadRow,
          $$StudyDownloadsTableFilterComposer,
          $$StudyDownloadsTableOrderingComposer,
          $$StudyDownloadsTableAnnotationComposer,
          $$StudyDownloadsTableCreateCompanionBuilder,
          $$StudyDownloadsTableUpdateCompanionBuilder,
          (
            StudyDownloadRow,
            BaseReferences<
              _$StudyDatabase,
              $StudyDownloadsTable,
              StudyDownloadRow
            >,
          ),
          StudyDownloadRow,
          PrefetchHooks Function()
        > {
  $$StudyDownloadsTableTableManager(
    _$StudyDatabase db,
    $StudyDownloadsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StudyDownloadsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StudyDownloadsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StudyDownloadsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> environmentId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> subjectId = const Value.absent(),
                Value<String> releaseId = const Value.absent(),
                Value<String> assetId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> mime = const Value.absent(),
                Value<String> sha256 = const Value.absent(),
                Value<int> bytes = const Value.absent(),
                Value<String> path = const Value.absent(),
                Value<int> downloadedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StudyDownloadsCompanion(
                environmentId: environmentId,
                userId: userId,
                subjectId: subjectId,
                releaseId: releaseId,
                assetId: assetId,
                kind: kind,
                mime: mime,
                sha256: sha256,
                bytes: bytes,
                path: path,
                downloadedAt: downloadedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String environmentId,
                required String userId,
                required String subjectId,
                required String releaseId,
                required String assetId,
                required String kind,
                required String mime,
                required String sha256,
                required int bytes,
                required String path,
                required int downloadedAt,
                Value<int> rowid = const Value.absent(),
              }) => StudyDownloadsCompanion.insert(
                environmentId: environmentId,
                userId: userId,
                subjectId: subjectId,
                releaseId: releaseId,
                assetId: assetId,
                kind: kind,
                mime: mime,
                sha256: sha256,
                bytes: bytes,
                path: path,
                downloadedAt: downloadedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$StudyDownloadsTableProcessedTableManager =
    ProcessedTableManager<
      _$StudyDatabase,
      $StudyDownloadsTable,
      StudyDownloadRow,
      $$StudyDownloadsTableFilterComposer,
      $$StudyDownloadsTableOrderingComposer,
      $$StudyDownloadsTableAnnotationComposer,
      $$StudyDownloadsTableCreateCompanionBuilder,
      $$StudyDownloadsTableUpdateCompanionBuilder,
      (
        StudyDownloadRow,
        BaseReferences<_$StudyDatabase, $StudyDownloadsTable, StudyDownloadRow>,
      ),
      StudyDownloadRow,
      PrefetchHooks Function()
    >;
typedef $$StudyFiguresTableCreateCompanionBuilder =
    StudyFiguresCompanion Function({
      required String environmentId,
      required String userId,
      required String subjectId,
      required String figureKey,
      required String format,
      required String content,
      Value<String?> title,
      Value<String?> altText,
      Value<String?> caption,
      required String display,
      required int contentVersion,
      Value<String?> checksum,
      required String targetsJson,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$StudyFiguresTableUpdateCompanionBuilder =
    StudyFiguresCompanion Function({
      Value<String> environmentId,
      Value<String> userId,
      Value<String> subjectId,
      Value<String> figureKey,
      Value<String> format,
      Value<String> content,
      Value<String?> title,
      Value<String?> altText,
      Value<String?> caption,
      Value<String> display,
      Value<int> contentVersion,
      Value<String?> checksum,
      Value<String> targetsJson,
      Value<int> updatedAt,
      Value<int> rowid,
    });

class $$StudyFiguresTableFilterComposer
    extends Composer<_$StudyDatabase, $StudyFiguresTable> {
  $$StudyFiguresTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subjectId => $composableBuilder(
    column: $table.subjectId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get figureKey => $composableBuilder(
    column: $table.figureKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get format => $composableBuilder(
    column: $table.format,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get content => $composableBuilder(
    column: $table.content,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get altText => $composableBuilder(
    column: $table.altText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get caption => $composableBuilder(
    column: $table.caption,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get display => $composableBuilder(
    column: $table.display,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get contentVersion => $composableBuilder(
    column: $table.contentVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get checksum => $composableBuilder(
    column: $table.checksum,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get targetsJson => $composableBuilder(
    column: $table.targetsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StudyFiguresTableOrderingComposer
    extends Composer<_$StudyDatabase, $StudyFiguresTable> {
  $$StudyFiguresTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subjectId => $composableBuilder(
    column: $table.subjectId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get figureKey => $composableBuilder(
    column: $table.figureKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get format => $composableBuilder(
    column: $table.format,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get content => $composableBuilder(
    column: $table.content,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get altText => $composableBuilder(
    column: $table.altText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get caption => $composableBuilder(
    column: $table.caption,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get display => $composableBuilder(
    column: $table.display,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get contentVersion => $composableBuilder(
    column: $table.contentVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get checksum => $composableBuilder(
    column: $table.checksum,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetsJson => $composableBuilder(
    column: $table.targetsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StudyFiguresTableAnnotationComposer
    extends Composer<_$StudyDatabase, $StudyFiguresTable> {
  $$StudyFiguresTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get environmentId => $composableBuilder(
    column: $table.environmentId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get subjectId =>
      $composableBuilder(column: $table.subjectId, builder: (column) => column);

  GeneratedColumn<String> get figureKey =>
      $composableBuilder(column: $table.figureKey, builder: (column) => column);

  GeneratedColumn<String> get format =>
      $composableBuilder(column: $table.format, builder: (column) => column);

  GeneratedColumn<String> get content =>
      $composableBuilder(column: $table.content, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get altText =>
      $composableBuilder(column: $table.altText, builder: (column) => column);

  GeneratedColumn<String> get caption =>
      $composableBuilder(column: $table.caption, builder: (column) => column);

  GeneratedColumn<String> get display =>
      $composableBuilder(column: $table.display, builder: (column) => column);

  GeneratedColumn<int> get contentVersion => $composableBuilder(
    column: $table.contentVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get checksum =>
      $composableBuilder(column: $table.checksum, builder: (column) => column);

  GeneratedColumn<String> get targetsJson => $composableBuilder(
    column: $table.targetsJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$StudyFiguresTableTableManager
    extends
        RootTableManager<
          _$StudyDatabase,
          $StudyFiguresTable,
          StudyFigureRow,
          $$StudyFiguresTableFilterComposer,
          $$StudyFiguresTableOrderingComposer,
          $$StudyFiguresTableAnnotationComposer,
          $$StudyFiguresTableCreateCompanionBuilder,
          $$StudyFiguresTableUpdateCompanionBuilder,
          (
            StudyFigureRow,
            BaseReferences<_$StudyDatabase, $StudyFiguresTable, StudyFigureRow>,
          ),
          StudyFigureRow,
          PrefetchHooks Function()
        > {
  $$StudyFiguresTableTableManager(_$StudyDatabase db, $StudyFiguresTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StudyFiguresTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StudyFiguresTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StudyFiguresTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> environmentId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> subjectId = const Value.absent(),
                Value<String> figureKey = const Value.absent(),
                Value<String> format = const Value.absent(),
                Value<String> content = const Value.absent(),
                Value<String?> title = const Value.absent(),
                Value<String?> altText = const Value.absent(),
                Value<String?> caption = const Value.absent(),
                Value<String> display = const Value.absent(),
                Value<int> contentVersion = const Value.absent(),
                Value<String?> checksum = const Value.absent(),
                Value<String> targetsJson = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StudyFiguresCompanion(
                environmentId: environmentId,
                userId: userId,
                subjectId: subjectId,
                figureKey: figureKey,
                format: format,
                content: content,
                title: title,
                altText: altText,
                caption: caption,
                display: display,
                contentVersion: contentVersion,
                checksum: checksum,
                targetsJson: targetsJson,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String environmentId,
                required String userId,
                required String subjectId,
                required String figureKey,
                required String format,
                required String content,
                Value<String?> title = const Value.absent(),
                Value<String?> altText = const Value.absent(),
                Value<String?> caption = const Value.absent(),
                required String display,
                required int contentVersion,
                Value<String?> checksum = const Value.absent(),
                required String targetsJson,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => StudyFiguresCompanion.insert(
                environmentId: environmentId,
                userId: userId,
                subjectId: subjectId,
                figureKey: figureKey,
                format: format,
                content: content,
                title: title,
                altText: altText,
                caption: caption,
                display: display,
                contentVersion: contentVersion,
                checksum: checksum,
                targetsJson: targetsJson,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$StudyFiguresTableProcessedTableManager =
    ProcessedTableManager<
      _$StudyDatabase,
      $StudyFiguresTable,
      StudyFigureRow,
      $$StudyFiguresTableFilterComposer,
      $$StudyFiguresTableOrderingComposer,
      $$StudyFiguresTableAnnotationComposer,
      $$StudyFiguresTableCreateCompanionBuilder,
      $$StudyFiguresTableUpdateCompanionBuilder,
      (
        StudyFigureRow,
        BaseReferences<_$StudyDatabase, $StudyFiguresTable, StudyFigureRow>,
      ),
      StudyFigureRow,
      PrefetchHooks Function()
    >;

class $StudyDatabaseManager {
  final _$StudyDatabase _db;
  $StudyDatabaseManager(this._db);
  $$StudySubjectsTableTableManager get studySubjects =>
      $$StudySubjectsTableTableManager(_db, _db.studySubjects);
  $$StudyBooksTableTableManager get studyBooks =>
      $$StudyBooksTableTableManager(_db, _db.studyBooks);
  $$StudyUnitsTableTableManager get studyUnits =>
      $$StudyUnitsTableTableManager(_db, _db.studyUnits);
  $$StudyChaptersTableTableManager get studyChapters =>
      $$StudyChaptersTableTableManager(_db, _db.studyChapters);
  $$StudyLessonsTableTableManager get studyLessons =>
      $$StudyLessonsTableTableManager(_db, _db.studyLessons);
  $$StudyExercisesTableTableManager get studyExercises =>
      $$StudyExercisesTableTableManager(_db, _db.studyExercises);
  $$StudyCardsTableTableManager get studyCards =>
      $$StudyCardsTableTableManager(_db, _db.studyCards);
  $$SrsStatesTableTableManager get srsStates =>
      $$SrsStatesTableTableManager(_db, _db.srsStates);
  $$StudySessionsTableTableManager get studySessions =>
      $$StudySessionsTableTableManager(_db, _db.studySessions);
  $$RatingEventsTableTableManager get ratingEvents =>
      $$RatingEventsTableTableManager(_db, _db.ratingEvents);
  $$TutorMessagesTableTableManager get tutorMessages =>
      $$TutorMessagesTableTableManager(_db, _db.tutorMessages);
  $$PendingAiOperationsTableTableManager get pendingAiOperations =>
      $$PendingAiOperationsTableTableManager(_db, _db.pendingAiOperations);
  $$AppliedAiResultsTableTableManager get appliedAiResults =>
      $$AppliedAiResultsTableTableManager(_db, _db.appliedAiResults);
  $$StudyLibraryMetaTableTableManager get studyLibraryMeta =>
      $$StudyLibraryMetaTableTableManager(_db, _db.studyLibraryMeta);
  $$StudyDownloadsTableTableManager get studyDownloads =>
      $$StudyDownloadsTableTableManager(_db, _db.studyDownloads);
  $$StudyFiguresTableTableManager get studyFigures =>
      $$StudyFiguresTableTableManager(_db, _db.studyFigures);
}
