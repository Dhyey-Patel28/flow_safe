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
  static const VerificationMeta _dateMeta = const VerificationMeta('date');
  @override
  late final GeneratedColumn<DateTime> date = GeneratedColumn<DateTime>(
    'date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _flowLevelMeta = const VerificationMeta(
    'flowLevel',
  );
  @override
  late final GeneratedColumn<String> flowLevel = GeneratedColumn<String>(
    'flow_level',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
    if (data.containsKey('date')) {
      context.handle(
        _dateMeta,
        date.isAcceptableOrUnknown(data['date']!, _dateMeta),
      );
    } else if (isInserting) {
      context.missing(_dateMeta);
    }
    if (data.containsKey('flow_level')) {
      context.handle(
        _flowLevelMeta,
        flowLevel.isAcceptableOrUnknown(data['flow_level']!, _flowLevelMeta),
      );
    } else if (isInserting) {
      context.missing(_flowLevelMeta);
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
      date: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}date'],
      )!,
      flowLevel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}flow_level'],
      )!,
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
}

class CycleDayLogRow extends DataClass implements Insertable<CycleDayLogRow> {
  final String id;
  final DateTime date;
  final String flowLevel;
  final int? painLevel;
  final String? note;
  final DateTime createdAt;
  final DateTime updatedAt;
  const CycleDayLogRow({
    required this.id,
    required this.date,
    required this.flowLevel,
    this.painLevel,
    this.note,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['date'] = Variable<DateTime>(date);
    map['flow_level'] = Variable<String>(flowLevel);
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
      flowLevel: Value(flowLevel),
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
      flowLevel: serializer.fromJson<String>(json['flowLevel']),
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
      'flowLevel': serializer.toJson<String>(flowLevel),
      'painLevel': serializer.toJson<int?>(painLevel),
      'note': serializer.toJson<String?>(note),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  CycleDayLogRow copyWith({
    String? id,
    DateTime? date,
    String? flowLevel,
    Value<int?> painLevel = const Value.absent(),
    Value<String?> note = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => CycleDayLogRow(
    id: id ?? this.id,
    date: date ?? this.date,
    flowLevel: flowLevel ?? this.flowLevel,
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
  final Value<String> flowLevel;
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
    required String flowLevel,
    this.painLevel = const Value.absent(),
    this.note = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       date = Value(date),
       flowLevel = Value(flowLevel),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<CycleDayLogRow> custom({
    Expression<String>? id,
    Expression<DateTime>? date,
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
    Value<String>? flowLevel,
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
      map['date'] = Variable<DateTime>(date.value);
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
  static const VerificationMeta _dateMeta = const VerificationMeta('date');
  @override
  late final GeneratedColumn<DateTime> date = GeneratedColumn<DateTime>(
    'date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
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
    if (data.containsKey('date')) {
      context.handle(
        _dateMeta,
        date.isAcceptableOrUnknown(data['date']!, _dateMeta),
      );
    } else if (isInserting) {
      context.missing(_dateMeta);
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
      date: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}date'],
      )!,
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
    map['date'] = Variable<DateTime>(date);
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
    Expression<DateTime>? date,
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
      map['date'] = Variable<DateTime>(date.value);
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
  static const VerificationMeta _appLockEnabledMeta = const VerificationMeta(
    'appLockEnabled',
  );
  @override
  late final GeneratedColumn<bool> appLockEnabled = GeneratedColumn<bool>(
    'app_lock_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("app_lock_enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _privateSessionModeEnabledMeta =
      const VerificationMeta('privateSessionModeEnabled');
  @override
  late final GeneratedColumn<bool> privateSessionModeEnabled =
      GeneratedColumn<bool>(
        'private_session_mode_enabled',
        aliasedName,
        false,
        type: DriftSqlType.bool,
        requiredDuringInsert: false,
        defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("private_session_mode_enabled" IN (0, 1))',
        ),
        defaultValue: const Constant(false),
      );
  static const VerificationMeta _localBackupEnabledMeta =
      const VerificationMeta('localBackupEnabled');
  @override
  late final GeneratedColumn<bool> localBackupEnabled = GeneratedColumn<bool>(
    'local_backup_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("local_backup_enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _simpleModeEnabledMeta = const VerificationMeta(
    'simpleModeEnabled',
  );
  @override
  late final GeneratedColumn<bool> simpleModeEnabled = GeneratedColumn<bool>(
    'simple_mode_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("simple_mode_enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _fertilityFeaturesEnabledMeta =
      const VerificationMeta('fertilityFeaturesEnabled');
  @override
  late final GeneratedColumn<bool> fertilityFeaturesEnabled =
      GeneratedColumn<bool>(
        'fertility_features_enabled',
        aliasedName,
        false,
        type: DriftSqlType.bool,
        requiredDuringInsert: false,
        defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("fertility_features_enabled" IN (0, 1))',
        ),
        defaultValue: const Constant(false),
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
  @override
  List<GeneratedColumn> get $columns => [
    id,
    appLockEnabled,
    privateSessionModeEnabled,
    localBackupEnabled,
    simpleModeEnabled,
    fertilityFeaturesEnabled,
    notificationPrivacyMode,
    onboardingCompleted,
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
    if (data.containsKey('app_lock_enabled')) {
      context.handle(
        _appLockEnabledMeta,
        appLockEnabled.isAcceptableOrUnknown(
          data['app_lock_enabled']!,
          _appLockEnabledMeta,
        ),
      );
    }
    if (data.containsKey('private_session_mode_enabled')) {
      context.handle(
        _privateSessionModeEnabledMeta,
        privateSessionModeEnabled.isAcceptableOrUnknown(
          data['private_session_mode_enabled']!,
          _privateSessionModeEnabledMeta,
        ),
      );
    }
    if (data.containsKey('local_backup_enabled')) {
      context.handle(
        _localBackupEnabledMeta,
        localBackupEnabled.isAcceptableOrUnknown(
          data['local_backup_enabled']!,
          _localBackupEnabledMeta,
        ),
      );
    }
    if (data.containsKey('simple_mode_enabled')) {
      context.handle(
        _simpleModeEnabledMeta,
        simpleModeEnabled.isAcceptableOrUnknown(
          data['simple_mode_enabled']!,
          _simpleModeEnabledMeta,
        ),
      );
    }
    if (data.containsKey('fertility_features_enabled')) {
      context.handle(
        _fertilityFeaturesEnabledMeta,
        fertilityFeaturesEnabled.isAcceptableOrUnknown(
          data['fertility_features_enabled']!,
          _fertilityFeaturesEnabledMeta,
        ),
      );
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
      appLockEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}app_lock_enabled'],
      )!,
      privateSessionModeEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}private_session_mode_enabled'],
      )!,
      localBackupEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}local_backup_enabled'],
      )!,
      simpleModeEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}simple_mode_enabled'],
      )!,
      fertilityFeaturesEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}fertility_features_enabled'],
      )!,
      notificationPrivacyMode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notification_privacy_mode'],
      )!,
      onboardingCompleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}onboarding_completed'],
      )!,
    );
  }

  @override
  $SettingsKvTable createAlias(String alias) {
    return $SettingsKvTable(attachedDatabase, alias);
  }
}

class SettingsKvRow extends DataClass implements Insertable<SettingsKvRow> {
  final int id;
  final bool appLockEnabled;
  final bool privateSessionModeEnabled;
  final bool localBackupEnabled;
  final bool simpleModeEnabled;
  final bool fertilityFeaturesEnabled;
  final String notificationPrivacyMode;
  final bool onboardingCompleted;
  const SettingsKvRow({
    required this.id,
    required this.appLockEnabled,
    required this.privateSessionModeEnabled,
    required this.localBackupEnabled,
    required this.simpleModeEnabled,
    required this.fertilityFeaturesEnabled,
    required this.notificationPrivacyMode,
    required this.onboardingCompleted,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['app_lock_enabled'] = Variable<bool>(appLockEnabled);
    map['private_session_mode_enabled'] = Variable<bool>(
      privateSessionModeEnabled,
    );
    map['local_backup_enabled'] = Variable<bool>(localBackupEnabled);
    map['simple_mode_enabled'] = Variable<bool>(simpleModeEnabled);
    map['fertility_features_enabled'] = Variable<bool>(
      fertilityFeaturesEnabled,
    );
    map['notification_privacy_mode'] = Variable<String>(
      notificationPrivacyMode,
    );
    map['onboarding_completed'] = Variable<bool>(onboardingCompleted);
    return map;
  }

  SettingsKvCompanion toCompanion(bool nullToAbsent) {
    return SettingsKvCompanion(
      id: Value(id),
      appLockEnabled: Value(appLockEnabled),
      privateSessionModeEnabled: Value(privateSessionModeEnabled),
      localBackupEnabled: Value(localBackupEnabled),
      simpleModeEnabled: Value(simpleModeEnabled),
      fertilityFeaturesEnabled: Value(fertilityFeaturesEnabled),
      notificationPrivacyMode: Value(notificationPrivacyMode),
      onboardingCompleted: Value(onboardingCompleted),
    );
  }

  factory SettingsKvRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SettingsKvRow(
      id: serializer.fromJson<int>(json['id']),
      appLockEnabled: serializer.fromJson<bool>(json['appLockEnabled']),
      privateSessionModeEnabled: serializer.fromJson<bool>(
        json['privateSessionModeEnabled'],
      ),
      localBackupEnabled: serializer.fromJson<bool>(json['localBackupEnabled']),
      simpleModeEnabled: serializer.fromJson<bool>(json['simpleModeEnabled']),
      fertilityFeaturesEnabled: serializer.fromJson<bool>(
        json['fertilityFeaturesEnabled'],
      ),
      notificationPrivacyMode: serializer.fromJson<String>(
        json['notificationPrivacyMode'],
      ),
      onboardingCompleted: serializer.fromJson<bool>(
        json['onboardingCompleted'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'appLockEnabled': serializer.toJson<bool>(appLockEnabled),
      'privateSessionModeEnabled': serializer.toJson<bool>(
        privateSessionModeEnabled,
      ),
      'localBackupEnabled': serializer.toJson<bool>(localBackupEnabled),
      'simpleModeEnabled': serializer.toJson<bool>(simpleModeEnabled),
      'fertilityFeaturesEnabled': serializer.toJson<bool>(
        fertilityFeaturesEnabled,
      ),
      'notificationPrivacyMode': serializer.toJson<String>(
        notificationPrivacyMode,
      ),
      'onboardingCompleted': serializer.toJson<bool>(onboardingCompleted),
    };
  }

  SettingsKvRow copyWith({
    int? id,
    bool? appLockEnabled,
    bool? privateSessionModeEnabled,
    bool? localBackupEnabled,
    bool? simpleModeEnabled,
    bool? fertilityFeaturesEnabled,
    String? notificationPrivacyMode,
    bool? onboardingCompleted,
  }) => SettingsKvRow(
    id: id ?? this.id,
    appLockEnabled: appLockEnabled ?? this.appLockEnabled,
    privateSessionModeEnabled:
        privateSessionModeEnabled ?? this.privateSessionModeEnabled,
    localBackupEnabled: localBackupEnabled ?? this.localBackupEnabled,
    simpleModeEnabled: simpleModeEnabled ?? this.simpleModeEnabled,
    fertilityFeaturesEnabled:
        fertilityFeaturesEnabled ?? this.fertilityFeaturesEnabled,
    notificationPrivacyMode:
        notificationPrivacyMode ?? this.notificationPrivacyMode,
    onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
  );
  SettingsKvRow copyWithCompanion(SettingsKvCompanion data) {
    return SettingsKvRow(
      id: data.id.present ? data.id.value : this.id,
      appLockEnabled: data.appLockEnabled.present
          ? data.appLockEnabled.value
          : this.appLockEnabled,
      privateSessionModeEnabled: data.privateSessionModeEnabled.present
          ? data.privateSessionModeEnabled.value
          : this.privateSessionModeEnabled,
      localBackupEnabled: data.localBackupEnabled.present
          ? data.localBackupEnabled.value
          : this.localBackupEnabled,
      simpleModeEnabled: data.simpleModeEnabled.present
          ? data.simpleModeEnabled.value
          : this.simpleModeEnabled,
      fertilityFeaturesEnabled: data.fertilityFeaturesEnabled.present
          ? data.fertilityFeaturesEnabled.value
          : this.fertilityFeaturesEnabled,
      notificationPrivacyMode: data.notificationPrivacyMode.present
          ? data.notificationPrivacyMode.value
          : this.notificationPrivacyMode,
      onboardingCompleted: data.onboardingCompleted.present
          ? data.onboardingCompleted.value
          : this.onboardingCompleted,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SettingsKvRow(')
          ..write('id: $id, ')
          ..write('appLockEnabled: $appLockEnabled, ')
          ..write('privateSessionModeEnabled: $privateSessionModeEnabled, ')
          ..write('localBackupEnabled: $localBackupEnabled, ')
          ..write('simpleModeEnabled: $simpleModeEnabled, ')
          ..write('fertilityFeaturesEnabled: $fertilityFeaturesEnabled, ')
          ..write('notificationPrivacyMode: $notificationPrivacyMode, ')
          ..write('onboardingCompleted: $onboardingCompleted')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    appLockEnabled,
    privateSessionModeEnabled,
    localBackupEnabled,
    simpleModeEnabled,
    fertilityFeaturesEnabled,
    notificationPrivacyMode,
    onboardingCompleted,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SettingsKvRow &&
          other.id == this.id &&
          other.appLockEnabled == this.appLockEnabled &&
          other.privateSessionModeEnabled == this.privateSessionModeEnabled &&
          other.localBackupEnabled == this.localBackupEnabled &&
          other.simpleModeEnabled == this.simpleModeEnabled &&
          other.fertilityFeaturesEnabled == this.fertilityFeaturesEnabled &&
          other.notificationPrivacyMode == this.notificationPrivacyMode &&
          other.onboardingCompleted == this.onboardingCompleted);
}

class SettingsKvCompanion extends UpdateCompanion<SettingsKvRow> {
  final Value<int> id;
  final Value<bool> appLockEnabled;
  final Value<bool> privateSessionModeEnabled;
  final Value<bool> localBackupEnabled;
  final Value<bool> simpleModeEnabled;
  final Value<bool> fertilityFeaturesEnabled;
  final Value<String> notificationPrivacyMode;
  final Value<bool> onboardingCompleted;
  const SettingsKvCompanion({
    this.id = const Value.absent(),
    this.appLockEnabled = const Value.absent(),
    this.privateSessionModeEnabled = const Value.absent(),
    this.localBackupEnabled = const Value.absent(),
    this.simpleModeEnabled = const Value.absent(),
    this.fertilityFeaturesEnabled = const Value.absent(),
    this.notificationPrivacyMode = const Value.absent(),
    this.onboardingCompleted = const Value.absent(),
  });
  SettingsKvCompanion.insert({
    this.id = const Value.absent(),
    this.appLockEnabled = const Value.absent(),
    this.privateSessionModeEnabled = const Value.absent(),
    this.localBackupEnabled = const Value.absent(),
    this.simpleModeEnabled = const Value.absent(),
    this.fertilityFeaturesEnabled = const Value.absent(),
    this.notificationPrivacyMode = const Value.absent(),
    this.onboardingCompleted = const Value.absent(),
  });
  static Insertable<SettingsKvRow> custom({
    Expression<int>? id,
    Expression<bool>? appLockEnabled,
    Expression<bool>? privateSessionModeEnabled,
    Expression<bool>? localBackupEnabled,
    Expression<bool>? simpleModeEnabled,
    Expression<bool>? fertilityFeaturesEnabled,
    Expression<String>? notificationPrivacyMode,
    Expression<bool>? onboardingCompleted,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (appLockEnabled != null) 'app_lock_enabled': appLockEnabled,
      if (privateSessionModeEnabled != null)
        'private_session_mode_enabled': privateSessionModeEnabled,
      if (localBackupEnabled != null)
        'local_backup_enabled': localBackupEnabled,
      if (simpleModeEnabled != null) 'simple_mode_enabled': simpleModeEnabled,
      if (fertilityFeaturesEnabled != null)
        'fertility_features_enabled': fertilityFeaturesEnabled,
      if (notificationPrivacyMode != null)
        'notification_privacy_mode': notificationPrivacyMode,
      if (onboardingCompleted != null)
        'onboarding_completed': onboardingCompleted,
    });
  }

  SettingsKvCompanion copyWith({
    Value<int>? id,
    Value<bool>? appLockEnabled,
    Value<bool>? privateSessionModeEnabled,
    Value<bool>? localBackupEnabled,
    Value<bool>? simpleModeEnabled,
    Value<bool>? fertilityFeaturesEnabled,
    Value<String>? notificationPrivacyMode,
    Value<bool>? onboardingCompleted,
  }) {
    return SettingsKvCompanion(
      id: id ?? this.id,
      appLockEnabled: appLockEnabled ?? this.appLockEnabled,
      privateSessionModeEnabled:
          privateSessionModeEnabled ?? this.privateSessionModeEnabled,
      localBackupEnabled: localBackupEnabled ?? this.localBackupEnabled,
      simpleModeEnabled: simpleModeEnabled ?? this.simpleModeEnabled,
      fertilityFeaturesEnabled:
          fertilityFeaturesEnabled ?? this.fertilityFeaturesEnabled,
      notificationPrivacyMode:
          notificationPrivacyMode ?? this.notificationPrivacyMode,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (appLockEnabled.present) {
      map['app_lock_enabled'] = Variable<bool>(appLockEnabled.value);
    }
    if (privateSessionModeEnabled.present) {
      map['private_session_mode_enabled'] = Variable<bool>(
        privateSessionModeEnabled.value,
      );
    }
    if (localBackupEnabled.present) {
      map['local_backup_enabled'] = Variable<bool>(localBackupEnabled.value);
    }
    if (simpleModeEnabled.present) {
      map['simple_mode_enabled'] = Variable<bool>(simpleModeEnabled.value);
    }
    if (fertilityFeaturesEnabled.present) {
      map['fertility_features_enabled'] = Variable<bool>(
        fertilityFeaturesEnabled.value,
      );
    }
    if (notificationPrivacyMode.present) {
      map['notification_privacy_mode'] = Variable<String>(
        notificationPrivacyMode.value,
      );
    }
    if (onboardingCompleted.present) {
      map['onboarding_completed'] = Variable<bool>(onboardingCompleted.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SettingsKvCompanion(')
          ..write('id: $id, ')
          ..write('appLockEnabled: $appLockEnabled, ')
          ..write('privateSessionModeEnabled: $privateSessionModeEnabled, ')
          ..write('localBackupEnabled: $localBackupEnabled, ')
          ..write('simpleModeEnabled: $simpleModeEnabled, ')
          ..write('fertilityFeaturesEnabled: $fertilityFeaturesEnabled, ')
          ..write('notificationPrivacyMode: $notificationPrivacyMode, ')
          ..write('onboardingCompleted: $onboardingCompleted')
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
      required String flowLevel,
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
      Value<String> flowLevel,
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

  ColumnFilters<DateTime> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnFilters(column),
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

  ColumnOrderings<DateTime> get date => $composableBuilder(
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

  GeneratedColumn<DateTime> get date =>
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
                Value<String> flowLevel = const Value.absent(),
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
                required String flowLevel,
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

  ColumnFilters<DateTime> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnFilters(column),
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

  ColumnOrderings<DateTime> get date => $composableBuilder(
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

  GeneratedColumn<DateTime> get date =>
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
      Value<bool> appLockEnabled,
      Value<bool> privateSessionModeEnabled,
      Value<bool> localBackupEnabled,
      Value<bool> simpleModeEnabled,
      Value<bool> fertilityFeaturesEnabled,
      Value<String> notificationPrivacyMode,
      Value<bool> onboardingCompleted,
    });
typedef $$SettingsKvTableUpdateCompanionBuilder =
    SettingsKvCompanion Function({
      Value<int> id,
      Value<bool> appLockEnabled,
      Value<bool> privateSessionModeEnabled,
      Value<bool> localBackupEnabled,
      Value<bool> simpleModeEnabled,
      Value<bool> fertilityFeaturesEnabled,
      Value<String> notificationPrivacyMode,
      Value<bool> onboardingCompleted,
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

  ColumnFilters<bool> get appLockEnabled => $composableBuilder(
    column: $table.appLockEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get privateSessionModeEnabled => $composableBuilder(
    column: $table.privateSessionModeEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get localBackupEnabled => $composableBuilder(
    column: $table.localBackupEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get simpleModeEnabled => $composableBuilder(
    column: $table.simpleModeEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get fertilityFeaturesEnabled => $composableBuilder(
    column: $table.fertilityFeaturesEnabled,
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

  ColumnOrderings<bool> get appLockEnabled => $composableBuilder(
    column: $table.appLockEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get privateSessionModeEnabled => $composableBuilder(
    column: $table.privateSessionModeEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get localBackupEnabled => $composableBuilder(
    column: $table.localBackupEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get simpleModeEnabled => $composableBuilder(
    column: $table.simpleModeEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get fertilityFeaturesEnabled => $composableBuilder(
    column: $table.fertilityFeaturesEnabled,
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

  GeneratedColumn<bool> get appLockEnabled => $composableBuilder(
    column: $table.appLockEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get privateSessionModeEnabled => $composableBuilder(
    column: $table.privateSessionModeEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get localBackupEnabled => $composableBuilder(
    column: $table.localBackupEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get simpleModeEnabled => $composableBuilder(
    column: $table.simpleModeEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get fertilityFeaturesEnabled => $composableBuilder(
    column: $table.fertilityFeaturesEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<String> get notificationPrivacyMode => $composableBuilder(
    column: $table.notificationPrivacyMode,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get onboardingCompleted => $composableBuilder(
    column: $table.onboardingCompleted,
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
                Value<bool> appLockEnabled = const Value.absent(),
                Value<bool> privateSessionModeEnabled = const Value.absent(),
                Value<bool> localBackupEnabled = const Value.absent(),
                Value<bool> simpleModeEnabled = const Value.absent(),
                Value<bool> fertilityFeaturesEnabled = const Value.absent(),
                Value<String> notificationPrivacyMode = const Value.absent(),
                Value<bool> onboardingCompleted = const Value.absent(),
              }) => SettingsKvCompanion(
                id: id,
                appLockEnabled: appLockEnabled,
                privateSessionModeEnabled: privateSessionModeEnabled,
                localBackupEnabled: localBackupEnabled,
                simpleModeEnabled: simpleModeEnabled,
                fertilityFeaturesEnabled: fertilityFeaturesEnabled,
                notificationPrivacyMode: notificationPrivacyMode,
                onboardingCompleted: onboardingCompleted,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<bool> appLockEnabled = const Value.absent(),
                Value<bool> privateSessionModeEnabled = const Value.absent(),
                Value<bool> localBackupEnabled = const Value.absent(),
                Value<bool> simpleModeEnabled = const Value.absent(),
                Value<bool> fertilityFeaturesEnabled = const Value.absent(),
                Value<String> notificationPrivacyMode = const Value.absent(),
                Value<bool> onboardingCompleted = const Value.absent(),
              }) => SettingsKvCompanion.insert(
                id: id,
                appLockEnabled: appLockEnabled,
                privateSessionModeEnabled: privateSessionModeEnabled,
                localBackupEnabled: localBackupEnabled,
                simpleModeEnabled: simpleModeEnabled,
                fertilityFeaturesEnabled: fertilityFeaturesEnabled,
                notificationPrivacyMode: notificationPrivacyMode,
                onboardingCompleted: onboardingCompleted,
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
