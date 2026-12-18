// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $CycleDayLogsTable extends CycleDayLogs
    with TableInfo<$CycleDayLogsTable, CycleDayLogRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CycleDayLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, String> date =
      GeneratedColumn<String>(
        'date',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
        defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
      ).withConverter<DateTime>($CycleDayLogsTable.$converterdate);
  static const VerificationMeta _flowLevelMeta = const VerificationMeta(
    'flowLevel',
  );
  @override
  late final GeneratedColumn<String> flowLevel = GeneratedColumn<String>(
    'flow_level',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _painLevelMeta = const VerificationMeta(
    'painLevel',
  );
  @override
  late final GeneratedColumn<int> painLevel = GeneratedColumn<int>(
    'pain_level',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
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
    requiredDuringInsert: true,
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
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    date,
    flowLevel,
    painLevel,
    note,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cycle_day_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<CycleDayLogRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('flow_level')) {
      context.handle(
        _flowLevelMeta,
        flowLevel.isAcceptableOrUnknown(data['flow_level']!, _flowLevelMeta),
      );
    }
    if (data.containsKey('pain_level')) {
      context.handle(
        _painLevelMeta,
        painLevel.isAcceptableOrUnknown(data['pain_level']!, _painLevelMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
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
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CycleDayLogRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CycleDayLogRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      date: $CycleDayLogsTable.$converterdate.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}date'],
        )!,
      ),
      flowLevel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}flow_level'],
      ),
      painLevel: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pain_level'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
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
  $CycleDayLogsTable createAlias(String alias) {
    return $CycleDayLogsTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, String> $converterdate =
      const CalendarDateConverter();
}

class CycleDayLogRow extends DataClass implements Insertable<CycleDayLogRow> {
  final String id;
  final DateTime date;
  final String? flowLevel;
  final int? painLevel;
  final String? note;
  final DateTime createdAt;
  final DateTime updatedAt;
  const CycleDayLogRow({
    required this.id,
    required this.date,
    this.flowLevel,
    this.painLevel,
    this.note,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    {
      map['date'] = Variable<String>(
        $CycleDayLogsTable.$converterdate.toSql(date),
      );
    }
    if (!nullToAbsent || flowLevel != null) {
      map['flow_level'] = Variable<String>(flowLevel);
    }
    if (!nullToAbsent || painLevel != null) {
      map['pain_level'] = Variable<int>(painLevel);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  CycleDayLogsCompanion toCompanion(bool nullToAbsent) {
    return CycleDayLogsCompanion(
      id: Value(id),
      date: Value(date),
      flowLevel: flowLevel == null && nullToAbsent
          ? const Value.absent()
          : Value(flowLevel),
      painLevel: painLevel == null && nullToAbsent
          ? const Value.absent()
          : Value(painLevel),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory CycleDayLogRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CycleDayLogRow(
      id: serializer.fromJson<String>(json['id']),
      date: serializer.fromJson<DateTime>(json['date']),
      flowLevel: serializer.fromJson<String?>(json['flowLevel']),
      painLevel: serializer.fromJson<int?>(json['painLevel']),
      note: serializer.fromJson<String?>(json['note']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'date': serializer.toJson<DateTime>(date),
      'flowLevel': serializer.toJson<String?>(flowLevel),
      'painLevel': serializer.toJson<int?>(painLevel),
      'note': serializer.toJson<String?>(note),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  CycleDayLogRow copyWith({
    String? id,
    DateTime? date,
    Value<String?> flowLevel = const Value.absent(),
    Value<int?> painLevel = const Value.absent(),
    Value<String?> note = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => CycleDayLogRow(
    id: id ?? this.id,
    date: date ?? this.date,
    flowLevel: flowLevel.present ? flowLevel.value : this.flowLevel,
    painLevel: painLevel.present ? painLevel.value : this.painLevel,
    note: note.present ? note.value : this.note,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  CycleDayLogRow copyWithCompanion(CycleDayLogsCompanion data) {
    return CycleDayLogRow(
      id: data.id.present ? data.id.value : this.id,
      date: data.date.present ? data.date.value : this.date,
      flowLevel: data.flowLevel.present ? data.flowLevel.value : this.flowLevel,
      painLevel: data.painLevel.present ? data.painLevel.value : this.painLevel,
      note: data.note.present ? data.note.value : this.note,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CycleDayLogRow(')
          ..write('id: $id, ')
          ..write('date: $date, ')
          ..write('flowLevel: $flowLevel, ')
          ..write('painLevel: $painLevel, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, date, flowLevel, painLevel, note, createdAt, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CycleDayLogRow &&
          other.id == this.id &&
          other.date == this.date &&
          other.flowLevel == this.flowLevel &&
          other.painLevel == this.painLevel &&
          other.note == this.note &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class CycleDayLogsCompanion extends UpdateCompanion<CycleDayLogRow> {
  final Value<String> id;
  final Value<DateTime> date;
  final Value<String?> flowLevel;
  final Value<int?> painLevel;
  final Value<String?> note;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const CycleDayLogsCompanion({
    this.id = const Value.absent(),
    this.date = const Value.absent(),
    this.flowLevel = const Value.absent(),
    this.painLevel = const Value.absent(),
    this.note = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CycleDayLogsCompanion.insert({
    required String id,
    required DateTime date,
    this.flowLevel = const Value.absent(),
    this.painLevel = const Value.absent(),
    this.note = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       date = Value(date),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<CycleDayLogRow> custom({
    Expression<String>? id,
    Expression<String>? date,
    Expression<String>? flowLevel,
    Expression<int>? painLevel,
    Expression<String>? note,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (date != null) 'date': date,
      if (flowLevel != null) 'flow_level': flowLevel,
      if (painLevel != null) 'pain_level': painLevel,
      if (note != null) 'note': note,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CycleDayLogsCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? date,
    Value<String?>? flowLevel,
    Value<int?>? painLevel,
    Value<String?>? note,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return CycleDayLogsCompanion(
      id: id ?? this.id,
      date: date ?? this.date,
      flowLevel: flowLevel ?? this.flowLevel,
      painLevel: painLevel ?? this.painLevel,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (date.present) {
      map['date'] = Variable<String>(
        $CycleDayLogsTable.$converterdate.toSql(date.value),
      );
    }
    if (flowLevel.present) {
      map['flow_level'] = Variable<String>(flowLevel.value);
    }
    if (painLevel.present) {
      map['pain_level'] = Variable<int>(painLevel.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CycleDayLogsCompanion(')
          ..write('id: $id, ')
          ..write('date: $date, ')
          ..write('flowLevel: $flowLevel, ')
          ..write('painLevel: $painLevel, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SymptomLogsTable extends SymptomLogs
    with TableInfo<$SymptomLogsTable, SymptomLogRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SymptomLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, String> date =
      GeneratedColumn<String>(
        'date',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($SymptomLogsTable.$converterdate);
  static const VerificationMeta _symptomIdMeta = const VerificationMeta(
    'symptomId',
  );
  @override
  late final GeneratedColumn<String> symptomId = GeneratedColumn<String>(
    'symptom_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _severityMeta = const VerificationMeta(
    'severity',
  );
  @override
  late final GeneratedColumn<int> severity = GeneratedColumn<int>(
    'severity',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, date, symptomId, severity, note];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'symptom_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<SymptomLogRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('symptom_id')) {
      context.handle(
        _symptomIdMeta,
        symptomId.isAcceptableOrUnknown(data['symptom_id']!, _symptomIdMeta),
      );
    } else if (isInserting) {
      context.missing(_symptomIdMeta);
    }
    if (data.containsKey('severity')) {
      context.handle(
        _severityMeta,
        severity.isAcceptableOrUnknown(data['severity']!, _severityMeta),
      );
    } else if (isInserting) {
      context.missing(_severityMeta);
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SymptomLogRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SymptomLogRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      date: $SymptomLogsTable.$converterdate.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}date'],
        )!,
      ),
      symptomId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}symptom_id'],
      )!,
      severity: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}severity'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
    );
  }

  @override
  $SymptomLogsTable createAlias(String alias) {
    return $SymptomLogsTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, String> $converterdate =
      const CalendarDateConverter();
}

class SymptomLogRow extends DataClass implements Insertable<SymptomLogRow> {
  final String id;
  final DateTime date;
  final String symptomId;
  final int severity;
  final String? note;
  const SymptomLogRow({
    required this.id,
    required this.date,
    required this.symptomId,
    required this.severity,
    this.note,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    {
      map['date'] = Variable<String>(
        $SymptomLogsTable.$converterdate.toSql(date),
      );
    }
    map['symptom_id'] = Variable<String>(symptomId);
    map['severity'] = Variable<int>(severity);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    return map;
  }

  SymptomLogsCompanion toCompanion(bool nullToAbsent) {
    return SymptomLogsCompanion(
      id: Value(id),
      date: Value(date),
      symptomId: Value(symptomId),
      severity: Value(severity),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
    );
  }

  factory SymptomLogRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SymptomLogRow(
      id: serializer.fromJson<String>(json['id']),
      date: serializer.fromJson<DateTime>(json['date']),
      symptomId: serializer.fromJson<String>(json['symptomId']),
      severity: serializer.fromJson<int>(json['severity']),
      note: serializer.fromJson<String?>(json['note']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'date': serializer.toJson<DateTime>(date),
      'symptomId': serializer.toJson<String>(symptomId),
      'severity': serializer.toJson<int>(severity),
      'note': serializer.toJson<String?>(note),
    };
  }

  SymptomLogRow copyWith({
    String? id,
    DateTime? date,
    String? symptomId,
    int? severity,
    Value<String?> note = const Value.absent(),
  }) => SymptomLogRow(
    id: id ?? this.id,
    date: date ?? this.date,
    symptomId: symptomId ?? this.symptomId,
    severity: severity ?? this.severity,
    note: note.present ? note.value : this.note,
  );
  SymptomLogRow copyWithCompanion(SymptomLogsCompanion data) {
    return SymptomLogRow(
      id: data.id.present ? data.id.value : this.id,
      date: data.date.present ? data.date.value : this.date,
      symptomId: data.symptomId.present ? data.symptomId.value : this.symptomId,
      severity: data.severity.present ? data.severity.value : this.severity,
      note: data.note.present ? data.note.value : this.note,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SymptomLogRow(')
          ..write('id: $id, ')
          ..write('date: $date, ')
          ..write('symptomId: $symptomId, ')
          ..write('severity: $severity, ')
          ..write('note: $note')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, date, symptomId, severity, note);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SymptomLogRow &&
          other.id == this.id &&
          other.date == this.date &&
          other.symptomId == this.symptomId &&
          other.severity == this.severity &&
          other.note == this.note);
}

class SymptomLogsCompanion extends UpdateCompanion<SymptomLogRow> {
  final Value<String> id;
  final Value<DateTime> date;
  final Value<String> symptomId;
  final Value<int> severity;
  final Value<String?> note;
  final Value<int> rowid;
  const SymptomLogsCompanion({
    this.id = const Value.absent(),
    this.date = const Value.absent(),
    this.symptomId = const Value.absent(),
    this.severity = const Value.absent(),
    this.note = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SymptomLogsCompanion.insert({
    required String id,
    required DateTime date,
    required String symptomId,
    required int severity,
    this.note = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       date = Value(date),
       symptomId = Value(symptomId),
       severity = Value(severity);
  static Insertable<SymptomLogRow> custom({
    Expression<String>? id,
    Expression<String>? date,
    Expression<String>? symptomId,
    Expression<int>? severity,
    Expression<String>? note,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (date != null) 'date': date,
      if (symptomId != null) 'symptom_id': symptomId,
      if (severity != null) 'severity': severity,
      if (note != null) 'note': note,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SymptomLogsCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? date,
    Value<String>? symptomId,
    Value<int>? severity,
    Value<String?>? note,
    Value<int>? rowid,
  }) {
    return SymptomLogsCompanion(
      id: id ?? this.id,
      date: date ?? this.date,
      symptomId: symptomId ?? this.symptomId,
      severity: severity ?? this.severity,
      note: note ?? this.note,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (date.present) {
      map['date'] = Variable<String>(
        $SymptomLogsTable.$converterdate.toSql(date.value),
      );
    }
    if (symptomId.present) {
      map['symptom_id'] = Variable<String>(symptomId.value);
    }
    if (severity.present) {
      map['severity'] = Variable<int>(severity.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SymptomLogsCompanion(')
          ..write('id: $id, ')
          ..write('date: $date, ')
          ..write('symptomId: $symptomId, ')
          ..write('severity: $severity, ')
          ..write('note: $note, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SettingsKvTable extends SettingsKv
    with TableInfo<$SettingsKvTable, SettingsKvRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SettingsKvTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _notificationPrivacyModeMeta =
      const VerificationMeta('notificationPrivacyMode');
  @override
  late final GeneratedColumn<String> notificationPrivacyMode =
      GeneratedColumn<String>(
        'notification_privacy_mode',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('private'),
      );
  static const VerificationMeta _onboardingCompletedMeta =
      const VerificationMeta('onboardingCompleted');
  @override
  late final GeneratedColumn<bool> onboardingCompleted = GeneratedColumn<bool>(
    'onboarding_completed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("onboarding_completed" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _committedRestoreIdMeta =
      const VerificationMeta('committedRestoreId');
  @override
  late final GeneratedColumn<String> committedRestoreId =
      GeneratedColumn<String>(
        'committed_restore_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    notificationPrivacyMode,
    onboardingCompleted,
    committedRestoreId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'settings_kv';
  @override
  VerificationContext validateIntegrity(
    Insertable<SettingsKvRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('notification_privacy_mode')) {
      context.handle(
        _notificationPrivacyModeMeta,
        notificationPrivacyMode.isAcceptableOrUnknown(
          data['notification_privacy_mode']!,
          _notificationPrivacyModeMeta,
        ),
      );
    }
    if (data.containsKey('onboarding_completed')) {
      context.handle(
        _onboardingCompletedMeta,
        onboardingCompleted.isAcceptableOrUnknown(
          data['onboarding_completed']!,
          _onboardingCompletedMeta,
        ),
      );
    }
    if (data.containsKey('committed_restore_id')) {
      context.handle(
        _committedRestoreIdMeta,
        committedRestoreId.isAcceptableOrUnknown(
          data['committed_restore_id']!,
          _committedRestoreIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SettingsKvRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SettingsKvRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      notificationPrivacyMode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notification_privacy_mode'],
      )!,
      onboardingCompleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}onboarding_completed'],
      )!,
      committedRestoreId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}committed_restore_id'],
      ),
    );
  }

  @override
  $SettingsKvTable createAlias(String alias) {
    return $SettingsKvTable(attachedDatabase, alias);
  }
}

class SettingsKvRow extends DataClass implements Insertable<SettingsKvRow> {
  final int id;
  final String notificationPrivacyMode;
  final bool onboardingCompleted;

  /// Id of the last restore whose transaction committed. Written inside the
  /// restore transaction, so after a crash FlowSafe can tell whether a
  /// pending undo copy belongs to a restore that really happened. Not a
  /// setting and never exported.
  final String? committedRestoreId;
  const SettingsKvRow({
    required this.id,
    required this.notificationPrivacyMode,
    required this.onboardingCompleted,
    this.committedRestoreId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['notification_privacy_mode'] = Variable<String>(
      notificationPrivacyMode,
    );
    map['onboarding_completed'] = Variable<bool>(onboardingCompleted);
    if (!nullToAbsent || committedRestoreId != null) {
      map['committed_restore_id'] = Variable<String>(committedRestoreId);
    }
    return map;
  }

  SettingsKvCompanion toCompanion(bool nullToAbsent) {
    return SettingsKvCompanion(
      id: Value(id),
      notificationPrivacyMode: Value(notificationPrivacyMode),
      onboardingCompleted: Value(onboardingCompleted),
      committedRestoreId: committedRestoreId == null && nullToAbsent
          ? const Value.absent()
          : Value(committedRestoreId),
    );
  }

  factory SettingsKvRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SettingsKvRow(
      id: serializer.fromJson<int>(json['id']),
      notificationPrivacyMode: serializer.fromJson<String>(
        json['notificationPrivacyMode'],
      ),
      onboardingCompleted: serializer.fromJson<bool>(
        json['onboardingCompleted'],
      ),
      committedRestoreId: serializer.fromJson<String?>(
        json['committedRestoreId'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'notificationPrivacyMode': serializer.toJson<String>(
        notificationPrivacyMode,
      ),
      'onboardingCompleted': serializer.toJson<bool>(onboardingCompleted),
      'committedRestoreId': serializer.toJson<String?>(committedRestoreId),
    };
  }

  SettingsKvRow copyWith({
    int? id,
    String? notificationPrivacyMode,
    bool? onboardingCompleted,
    Value<String?> committedRestoreId = const Value.absent(),
  }) => SettingsKvRow(
    id: id ?? this.id,
    notificationPrivacyMode:
        notificationPrivacyMode ?? this.notificationPrivacyMode,
    onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
    committedRestoreId: committedRestoreId.present
        ? committedRestoreId.value
        : this.committedRestoreId,
  );
  SettingsKvRow copyWithCompanion(SettingsKvCompanion data) {
    return SettingsKvRow(
      id: data.id.present ? data.id.value : this.id,
      notificationPrivacyMode: data.notificationPrivacyMode.present
          ? data.notificationPrivacyMode.value
          : this.notificationPrivacyMode,
      onboardingCompleted: data.onboardingCompleted.present
          ? data.onboardingCompleted.value
          : this.onboardingCompleted,
      committedRestoreId: data.committedRestoreId.present
          ? data.committedRestoreId.value
          : this.committedRestoreId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SettingsKvRow(')
          ..write('id: $id, ')
          ..write('notificationPrivacyMode: $notificationPrivacyMode, ')
          ..write('onboardingCompleted: $onboardingCompleted, ')
          ..write('committedRestoreId: $committedRestoreId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    notificationPrivacyMode,
    onboardingCompleted,
    committedRestoreId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SettingsKvRow &&
          other.id == this.id &&
          other.notificationPrivacyMode == this.notificationPrivacyMode &&
          other.onboardingCompleted == this.onboardingCompleted &&
          other.committedRestoreId == this.committedRestoreId);
}

class SettingsKvCompanion extends UpdateCompanion<SettingsKvRow> {
  final Value<int> id;
  final Value<String> notificationPrivacyMode;
  final Value<bool> onboardingCompleted;
  final Value<String?> committedRestoreId;
  const SettingsKvCompanion({
    this.id = const Value.absent(),
    this.notificationPrivacyMode = const Value.absent(),
    this.onboardingCompleted = const Value.absent(),
    this.committedRestoreId = const Value.absent(),
  });
  SettingsKvCompanion.insert({
    this.id = const Value.absent(),
    this.notificationPrivacyMode = const Value.absent(),
    this.onboardingCompleted = const Value.absent(),
    this.committedRestoreId = const Value.absent(),
  });
  static Insertable<SettingsKvRow> custom({
    Expression<int>? id,
    Expression<String>? notificationPrivacyMode,
    Expression<bool>? onboardingCompleted,
    Expression<String>? committedRestoreId,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (notificationPrivacyMode != null)
        'notification_privacy_mode': notificationPrivacyMode,
      if (onboardingCompleted != null)
        'onboarding_completed': onboardingCompleted,
      if (committedRestoreId != null)
        'committed_restore_id': committedRestoreId,
    });
  }

  SettingsKvCompanion copyWith({
    Value<int>? id,
    Value<String>? notificationPrivacyMode,
    Value<bool>? onboardingCompleted,
    Value<String?>? committedRestoreId,
  }) {
    return SettingsKvCompanion(
      id: id ?? this.id,
      notificationPrivacyMode:
          notificationPrivacyMode ?? this.notificationPrivacyMode,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      committedRestoreId: committedRestoreId ?? this.committedRestoreId,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (notificationPrivacyMode.present) {
      map['notification_privacy_mode'] = Variable<String>(
        notificationPrivacyMode.value,
      );
    }
    if (onboardingCompleted.present) {
      map['onboarding_completed'] = Variable<bool>(onboardingCompleted.value);
    }
    if (committedRestoreId.present) {
      map['committed_restore_id'] = Variable<String>(committedRestoreId.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SettingsKvCompanion(')
          ..write('id: $id, ')
          ..write('notificationPrivacyMode: $notificationPrivacyMode, ')
          ..write('onboardingCompleted: $onboardingCompleted, ')
          ..write('committedRestoreId: $committedRestoreId')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $CycleDayLogsTable cycleDayLogs = $CycleDayLogsTable(this);
  late final $SymptomLogsTable symptomLogs = $SymptomLogsTable(this);
  late final $SettingsKvTable settingsKv = $SettingsKvTable(this);
  late final Index symptomLogsDateIdx = Index(
    'symptom_logs_date_idx',
    'CREATE INDEX symptom_logs_date_idx ON symptom_logs (date)',
  );
  late final CycleLogDao cycleLogDao = CycleLogDao(this as AppDatabase);
  late final SymptomDao symptomDao = SymptomDao(this as AppDatabase);
  late final SettingsDao settingsDao = SettingsDao(this as AppDatabase);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    cycleDayLogs,
    symptomLogs,
    settingsKv,
    symptomLogsDateIdx,
  ];
}

typedef $$CycleDayLogsTableCreateCompanionBuilder =
    CycleDayLogsCompanion Function({
      required String id,
      required DateTime date,
      Value<String?> flowLevel,
      Value<int?> painLevel,
      Value<String?> note,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$CycleDayLogsTableUpdateCompanionBuilder =
    CycleDayLogsCompanion Function({
      Value<String> id,
      Value<DateTime> date,
      Value<String?> flowLevel,
      Value<int?> painLevel,
      Value<String?> note,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$CycleDayLogsTableFilterComposer
    extends Composer<_$AppDatabase, $CycleDayLogsTable> {
  $$CycleDayLogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, String> get date =>
      $composableBuilder(
        column: $table.date,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get flowLevel => $composableBuilder(
    column: $table.flowLevel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get painLevel => $composableBuilder(
    column: $table.painLevel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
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

class $$CycleDayLogsTableOrderingComposer
    extends Composer<_$AppDatabase, $CycleDayLogsTable> {
  $$CycleDayLogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get flowLevel => $composableBuilder(
    column: $table.flowLevel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get painLevel => $composableBuilder(
    column: $table.painLevel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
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

class $$CycleDayLogsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CycleDayLogsTable> {
  $$CycleDayLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, String> get date =>
      $composableBuilder(column: $table.date, builder: (column) => column);

  GeneratedColumn<String> get flowLevel =>
      $composableBuilder(column: $table.flowLevel, builder: (column) => column);

  GeneratedColumn<int> get painLevel =>
      $composableBuilder(column: $table.painLevel, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$CycleDayLogsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CycleDayLogsTable,
          CycleDayLogRow,
          $$CycleDayLogsTableFilterComposer,
          $$CycleDayLogsTableOrderingComposer,
          $$CycleDayLogsTableAnnotationComposer,
          $$CycleDayLogsTableCreateCompanionBuilder,
          $$CycleDayLogsTableUpdateCompanionBuilder,
          (
            CycleDayLogRow,
            BaseReferences<_$AppDatabase, $CycleDayLogsTable, CycleDayLogRow>,
          ),
          CycleDayLogRow,
          PrefetchHooks Function()
        > {
  $$CycleDayLogsTableTableManager(_$AppDatabase db, $CycleDayLogsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CycleDayLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CycleDayLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CycleDayLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> date = const Value.absent(),
                Value<String?> flowLevel = const Value.absent(),
                Value<int?> painLevel = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CycleDayLogsCompanion(
                id: id,
                date: date,
                flowLevel: flowLevel,
                painLevel: painLevel,
                note: note,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required DateTime date,
                Value<String?> flowLevel = const Value.absent(),
                Value<int?> painLevel = const Value.absent(),
                Value<String?> note = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => CycleDayLogsCompanion.insert(
                id: id,
                date: date,
                flowLevel: flowLevel,
                painLevel: painLevel,
                note: note,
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

typedef $$CycleDayLogsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CycleDayLogsTable,
      CycleDayLogRow,
      $$CycleDayLogsTableFilterComposer,
      $$CycleDayLogsTableOrderingComposer,
      $$CycleDayLogsTableAnnotationComposer,
      $$CycleDayLogsTableCreateCompanionBuilder,
      $$CycleDayLogsTableUpdateCompanionBuilder,
      (
        CycleDayLogRow,
        BaseReferences<_$AppDatabase, $CycleDayLogsTable, CycleDayLogRow>,
      ),
      CycleDayLogRow,
      PrefetchHooks Function()
    >;
typedef $$SymptomLogsTableCreateCompanionBuilder =
    SymptomLogsCompanion Function({
      required String id,
      required DateTime date,
      required String symptomId,
      required int severity,
      Value<String?> note,
      Value<int> rowid,
    });
typedef $$SymptomLogsTableUpdateCompanionBuilder =
    SymptomLogsCompanion Function({
      Value<String> id,
      Value<DateTime> date,
      Value<String> symptomId,
      Value<int> severity,
      Value<String?> note,
      Value<int> rowid,
    });

class $$SymptomLogsTableFilterComposer
    extends Composer<_$AppDatabase, $SymptomLogsTable> {
  $$SymptomLogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, String> get date =>
      $composableBuilder(
        column: $table.date,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get symptomId => $composableBuilder(
    column: $table.symptomId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get severity => $composableBuilder(
    column: $table.severity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SymptomLogsTableOrderingComposer
    extends Composer<_$AppDatabase, $SymptomLogsTable> {
  $$SymptomLogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get symptomId => $composableBuilder(
    column: $table.symptomId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get severity => $composableBuilder(
    column: $table.severity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SymptomLogsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SymptomLogsTable> {
  $$SymptomLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, String> get date =>
      $composableBuilder(column: $table.date, builder: (column) => column);

  GeneratedColumn<String> get symptomId =>
      $composableBuilder(column: $table.symptomId, builder: (column) => column);

  GeneratedColumn<int> get severity =>
      $composableBuilder(column: $table.severity, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);
}

class $$SymptomLogsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SymptomLogsTable,
          SymptomLogRow,
          $$SymptomLogsTableFilterComposer,
          $$SymptomLogsTableOrderingComposer,
          $$SymptomLogsTableAnnotationComposer,
          $$SymptomLogsTableCreateCompanionBuilder,
          $$SymptomLogsTableUpdateCompanionBuilder,
          (
            SymptomLogRow,
            BaseReferences<_$AppDatabase, $SymptomLogsTable, SymptomLogRow>,
          ),
          SymptomLogRow,
          PrefetchHooks Function()
        > {
  $$SymptomLogsTableTableManager(_$AppDatabase db, $SymptomLogsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SymptomLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SymptomLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SymptomLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> date = const Value.absent(),
                Value<String> symptomId = const Value.absent(),
                Value<int> severity = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SymptomLogsCompanion(
                id: id,
                date: date,
                symptomId: symptomId,
                severity: severity,
                note: note,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required DateTime date,
                required String symptomId,
                required int severity,
                Value<String?> note = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SymptomLogsCompanion.insert(
                id: id,
                date: date,
                symptomId: symptomId,
                severity: severity,
                note: note,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SymptomLogsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SymptomLogsTable,
      SymptomLogRow,
      $$SymptomLogsTableFilterComposer,
      $$SymptomLogsTableOrderingComposer,
      $$SymptomLogsTableAnnotationComposer,
      $$SymptomLogsTableCreateCompanionBuilder,
      $$SymptomLogsTableUpdateCompanionBuilder,
      (
        SymptomLogRow,
        BaseReferences<_$AppDatabase, $SymptomLogsTable, SymptomLogRow>,
      ),
      SymptomLogRow,
      PrefetchHooks Function()
    >;
typedef $$SettingsKvTableCreateCompanionBuilder =
    SettingsKvCompanion Function({
      Value<int> id,
      Value<String> notificationPrivacyMode,
      Value<bool> onboardingCompleted,
      Value<String?> committedRestoreId,
    });
typedef $$SettingsKvTableUpdateCompanionBuilder =
    SettingsKvCompanion Function({
      Value<int> id,
      Value<String> notificationPrivacyMode,
      Value<bool> onboardingCompleted,
      Value<String?> committedRestoreId,
    });

class $$SettingsKvTableFilterComposer
    extends Composer<_$AppDatabase, $SettingsKvTable> {
  $$SettingsKvTableFilterComposer({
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

  ColumnFilters<String> get notificationPrivacyMode => $composableBuilder(
    column: $table.notificationPrivacyMode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get onboardingCompleted => $composableBuilder(
    column: $table.onboardingCompleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get committedRestoreId => $composableBuilder(
    column: $table.committedRestoreId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SettingsKvTableOrderingComposer
    extends Composer<_$AppDatabase, $SettingsKvTable> {
  $$SettingsKvTableOrderingComposer({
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

  ColumnOrderings<String> get notificationPrivacyMode => $composableBuilder(
    column: $table.notificationPrivacyMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get onboardingCompleted => $composableBuilder(
    column: $table.onboardingCompleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get committedRestoreId => $composableBuilder(
    column: $table.committedRestoreId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SettingsKvTableAnnotationComposer
    extends Composer<_$AppDatabase, $SettingsKvTable> {
  $$SettingsKvTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get notificationPrivacyMode => $composableBuilder(
    column: $table.notificationPrivacyMode,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get onboardingCompleted => $composableBuilder(
    column: $table.onboardingCompleted,
    builder: (column) => column,
  );

  GeneratedColumn<String> get committedRestoreId => $composableBuilder(
    column: $table.committedRestoreId,
    builder: (column) => column,
  );
}

class $$SettingsKvTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SettingsKvTable,
          SettingsKvRow,
          $$SettingsKvTableFilterComposer,
          $$SettingsKvTableOrderingComposer,
          $$SettingsKvTableAnnotationComposer,
          $$SettingsKvTableCreateCompanionBuilder,
          $$SettingsKvTableUpdateCompanionBuilder,
          (
            SettingsKvRow,
            BaseReferences<_$AppDatabase, $SettingsKvTable, SettingsKvRow>,
          ),
          SettingsKvRow,
          PrefetchHooks Function()
        > {
  $$SettingsKvTableTableManager(_$AppDatabase db, $SettingsKvTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SettingsKvTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SettingsKvTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SettingsKvTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> notificationPrivacyMode = const Value.absent(),
                Value<bool> onboardingCompleted = const Value.absent(),
                Value<String?> committedRestoreId = const Value.absent(),
              }) => SettingsKvCompanion(
                id: id,
                notificationPrivacyMode: notificationPrivacyMode,
                onboardingCompleted: onboardingCompleted,
                committedRestoreId: committedRestoreId,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> notificationPrivacyMode = const Value.absent(),
                Value<bool> onboardingCompleted = const Value.absent(),
                Value<String?> committedRestoreId = const Value.absent(),
              }) => SettingsKvCompanion.insert(
                id: id,
                notificationPrivacyMode: notificationPrivacyMode,
                onboardingCompleted: onboardingCompleted,
                committedRestoreId: committedRestoreId,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SettingsKvTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SettingsKvTable,
      SettingsKvRow,
      $$SettingsKvTableFilterComposer,
      $$SettingsKvTableOrderingComposer,
      $$SettingsKvTableAnnotationComposer,
      $$SettingsKvTableCreateCompanionBuilder,
      $$SettingsKvTableUpdateCompanionBuilder,
      (
        SettingsKvRow,
        BaseReferences<_$AppDatabase, $SettingsKvTable, SettingsKvRow>,
      ),
      SettingsKvRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$CycleDayLogsTableTableManager get cycleDayLogs =>
      $$CycleDayLogsTableTableManager(_db, _db.cycleDayLogs);
  $$SymptomLogsTableTableManager get symptomLogs =>
      $$SymptomLogsTableTableManager(_db, _db.symptomLogs);
  $$SettingsKvTableTableManager get settingsKv =>
      $$SettingsKvTableTableManager(_db, _db.settingsKv);
}
