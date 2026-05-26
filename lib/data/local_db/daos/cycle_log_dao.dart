import 'package:drift/drift.dart';

import '../app_database.dart';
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
          ..where((t) => t.date.isBetweenValues(start, endInclusive))
          ..orderBy([(t) => OrderingTerm.asc(t.date)]))
        .watch();
  }

  Stream<CycleDayLogRow?> watchForDate(DateTime date) {
    return (select(
      cycleDayLogs,
    )..where((t) => t.date.equals(date))).watchSingleOrNull();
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

  Future<int> deleteForDate(DateTime date) {
    return (delete(cycleDayLogs)..where((t) => t.date.equals(date))).go();
  }

  Future<int> deleteAll() {
    return delete(cycleDayLogs).go();
  }
}
