import 'package:drift/drift.dart' show Value;

import '../local_db/app_database.dart';
import '../local_db/date_utils_local.dart';
import '../models/cycle_day_log.dart';
import '../models/flow_level.dart';

/// Reads/writes daily flow logs. Implementations must normalize all `date`
/// inputs through [DateUtilsLocal.dateOnly] before hitting storage.
abstract class CycleLogRepository {
  Stream<List<CycleDayLog>> watchAll();

  Stream<List<CycleDayLog>> watchBetween(DateTime start, DateTime endInclusive);

  Stream<List<CycleDayLog>> watchMonth(DateTime anyDayInMonth);

  Stream<CycleDayLog?> watchForDate(DateTime date);

  Future<List<CycleDayLog>> recent({int limit = 10});

  Future<List<CycleDayLog>> all();

  Future<void> upsert(CycleDayLog log);

  /// Saves [log] only if its day has no log yet, atomically. Returns
  /// whether it was saved; an existing log is never changed.
  Future<bool> insertIfDayIsFree(CycleDayLog log);

  /// Saves every log whose day is free, all or nothing: if any write fails,
  /// none are kept. Returns how many were saved; days that already have a
  /// log are left as they are.
  Future<int> insertManyIfFree(List<CycleDayLog> logs);

  Future<void> deleteForDate(DateTime date);
}

class DriftCycleLogRepository implements CycleLogRepository {
  DriftCycleLogRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<CycleDayLog>> watchAll() {
    return _db.cycleLogDao.watchAll().map(_mapRows);
  }

  @override
  Stream<List<CycleDayLog>> watchBetween(
    DateTime start,
    DateTime endInclusive,
  ) {
    return _db.cycleLogDao
        .watchBetween(
          DateUtilsLocal.dateOnly(start),
          DateUtilsLocal.dateOnly(endInclusive),
        )
        .map(_mapRows);
  }

  @override
  Stream<List<CycleDayLog>> watchMonth(DateTime anyDayInMonth) {
    return watchBetween(
      DateUtilsLocal.startOfMonth(anyDayInMonth),
      DateUtilsLocal.endOfMonth(anyDayInMonth),
    );
  }

  @override
  Stream<CycleDayLog?> watchForDate(DateTime date) {
    return _db.cycleLogDao
        .watchForDate(DateUtilsLocal.dateOnly(date))
        .map((row) => row == null ? null : _mapRow(row));
  }

  @override
  Future<List<CycleDayLog>> recent({int limit = 10}) async {
    final rows = await _db.cycleLogDao.recent(limit: limit);
    return _mapRows(rows);
  }

  @override
  Future<List<CycleDayLog>> all() async {
    final rows = await _db.cycleLogDao.all();
    return _mapRows(rows);
  }

  @override
  Future<void> upsert(CycleDayLog log) {
    final dateOnly = DateUtilsLocal.dateOnly(log.date);
    return _db.cycleLogDao.upsertByDate(
      CycleDayLogsCompanion(
        id: Value(log.id),
        date: Value(dateOnly),
        flowLevel: Value(log.flowLevel?.value),
        painLevel: Value(log.painLevel),
        note: Value(log.note),
        createdAt: Value(log.createdAt),
        updatedAt: Value(log.updatedAt),
      ),
    );
  }

  @override
  Future<bool> insertIfDayIsFree(CycleDayLog log) {
    return _db.cycleLogDao.insertIfDayIsFree(
      CycleDayLogsCompanion(
        id: Value(log.id),
        date: Value(DateUtilsLocal.dateOnly(log.date)),
        flowLevel: Value(log.flowLevel?.value),
        painLevel: Value(log.painLevel),
        note: Value(log.note),
        createdAt: Value(log.createdAt),
        updatedAt: Value(log.updatedAt),
      ),
    );
  }

  @override
  Future<int> insertManyIfFree(List<CycleDayLog> logs) {
    return _db.transaction(() async {
      var added = 0;
      for (final log in logs) {
        if (await insertIfDayIsFree(log)) added++;
      }
      return added;
    });
  }

  @override
  Future<void> deleteForDate(DateTime date) {
    return _db.cycleLogDao.deleteForDate(DateUtilsLocal.dateOnly(date));
  }

  static List<CycleDayLog> _mapRows(List<CycleDayLogRow> rows) =>
      rows.map(_mapRow).toList(growable: false);

  static CycleDayLog _mapRow(CycleDayLogRow row) {
    return CycleDayLog(
      id: row.id,
      date: row.date,
      flowLevel: FlowLevel.tryFromValue(row.flowLevel),
      painLevel: row.painLevel,
      note: row.note,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }
}
