// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cycle_log_dao.dart';

// ignore_for_file: type=lint
mixin _$CycleLogDaoMixin on DatabaseAccessor<AppDatabase> {
  $CycleDayLogsTable get cycleDayLogs => attachedDatabase.cycleDayLogs;
  CycleLogDaoManager get managers => CycleLogDaoManager(this);
}

class CycleLogDaoManager {
  final _$CycleLogDaoMixin _db;
  CycleLogDaoManager(this._db);
  $$CycleDayLogsTableTableManager get cycleDayLogs =>
      $$CycleDayLogsTableTableManager(_db.attachedDatabase, _db.cycleDayLogs);
}
