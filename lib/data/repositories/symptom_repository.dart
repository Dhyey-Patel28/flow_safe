import 'package:drift/drift.dart' show Value;

import '../local_db/app_database.dart';
import '../local_db/date_utils_local.dart';
import '../models/symptom_log.dart';

abstract class SymptomRepository {
  Stream<List<SymptomLog>> watchForDate(DateTime date);

  Future<List<SymptomLog>> listForDate(DateTime date);

  Future<void> add(SymptomLog log);

  Future<void> deleteById(String id);
}

class DriftSymptomRepository implements SymptomRepository {
  DriftSymptomRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<SymptomLog>> watchForDate(DateTime date) {
    return _db.symptomDao
        .watchForDate(DateUtilsLocal.dateOnly(date))
        .map(_mapRows);
  }

  @override
  Future<List<SymptomLog>> listForDate(DateTime date) async {
    final rows = await _db.symptomDao.listForDate(
      DateUtilsLocal.dateOnly(date),
    );
    return _mapRows(rows);
  }

  @override
  Future<void> add(SymptomLog log) async {
    await _db.symptomDao.add(
      SymptomLogsCompanion(
        id: Value(log.id),
        date: Value(DateUtilsLocal.dateOnly(log.date)),
        symptomId: Value(log.symptomId),
        severity: Value(log.severity),
        note: Value(log.note),
      ),
    );
  }

  @override
  Future<void> deleteById(String id) async {
    await _db.symptomDao.deleteById(id);
  }

  static List<SymptomLog> _mapRows(List<SymptomLogRow> rows) =>
      rows.map(_mapRow).toList(growable: false);

  static SymptomLog _mapRow(SymptomLogRow row) {
    return SymptomLog(
      id: row.id,
      date: row.date,
      symptomId: row.symptomId,
      severity: row.severity,
      note: row.note,
    );
  }
}
