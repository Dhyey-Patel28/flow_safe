import 'package:drift/drift.dart';

import '../app_database.dart';
import '../date_utils_local.dart';
import '../tables/cycle_day_logs.dart';

part 'cycle_log_dao.g.dart';

@DriftAccessor(tables: [CycleDayLogs])
class CycleLogDao extends DatabaseAccessor<AppDatabase>
    with _$CycleLogDaoMixin {
  CycleLogDao(super.db);

  Stream<List<CycleDayLogRow>> watchAll() {
    return (select(
      cycleDayLogs,
    )..orderBy([(t) => OrderingTerm.asc(t.date)])).watch();
  }

  Stream<List<CycleDayLogRow>> watchBetween(
    DateTime start,
    DateTime endInclusive,
  ) {
    return (select(cycleDayLogs)
          ..where(
            (t) => t.date.isBetweenValues(
              DateUtilsLocal.toIsoDate(start),
              DateUtilsLocal.toIsoDate(endInclusive),
            ),
          )
          ..orderBy([(t) => OrderingTerm.asc(t.date)]))
        .watch();
  }

  Stream<CycleDayLogRow?> watchForDate(DateTime date) {
    return (select(
      cycleDayLogs,
    )..where((t) => t.date.equalsValue(date))).watchSingleOrNull();
  }

  Future<List<CycleDayLogRow>> recent({int limit = 10}) {
    return (select(cycleDayLogs)
          ..orderBy([(t) => OrderingTerm.desc(t.date)])
          ..limit(limit))
        .get();
  }

  Future<List<CycleDayLogRow>> all() {
    return (select(
      cycleDayLogs,
    )..orderBy([(t) => OrderingTerm.asc(t.date)])).get();
  }

  /// Insert or update by the unique `date` column. The row's `id` is
  /// preserved across updates so foreign references remain stable.
  Future<void> upsertByDate(CycleDayLogsCompanion entry) {
    return into(cycleDayLogs).insert(
      entry,
      onConflict: DoUpdate((_) => entry, target: [cycleDayLogs.date]),
    );
  }

  /// Inserts [entry] only if its day has no log yet, in one transaction.
  /// Returns whether it was inserted.
  Future<bool> insertIfDayIsFree(CycleDayLogsCompanion entry) {
    return transaction(() async {
      final existing = await (select(
        cycleDayLogs,
      )..where((t) => t.date.equalsValue(entry.date.value))).getSingleOrNull();
      if (existing != null) return false;
      await into(cycleDayLogs).insert(entry);
      return true;
    });
  }

  Future<int> deleteForDate(DateTime date) {
    return (delete(cycleDayLogs)..where((t) => t.date.equalsValue(date))).go();
  }

  Future<int> deleteAll() {
    return delete(cycleDayLogs).go();
  }
}
