// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'symptom_dao.dart';

// ignore_for_file: type=lint
mixin _$SymptomDaoMixin on DatabaseAccessor<AppDatabase> {
  $SymptomLogsTable get symptomLogs => attachedDatabase.symptomLogs;
  SymptomDaoManager get managers => SymptomDaoManager(this);
}

class SymptomDaoManager {
  final _$SymptomDaoMixin _db;
  SymptomDaoManager(this._db);
  $$SymptomLogsTableTableManager get symptomLogs =>
      $$SymptomLogsTableTableManager(_db.attachedDatabase, _db.symptomLogs);
}
