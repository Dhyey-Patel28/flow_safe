import 'package:drift/drift.dart' show Value;
import 'package:uuid/uuid.dart';

import '../local_db/app_database.dart';
import '../local_db/date_utils_local.dart';
import '../models/symptom_log.dart';

abstract class SymptomRepository {
  Stream<List<SymptomLog>> watchForDate(DateTime date);

  Stream<List<SymptomLog>> watchAll();

  Future<List<SymptomLog>> listForDate(DateTime date);

  /// Makes the day's symptoms exactly [desired] (symptom id to severity),
  /// keeping unchanged entries as they are.
  Future<void> replaceForDate(DateTime date, Map<String, int> desired);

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
  Stream<List<SymptomLog>> watchAll() =>
      _db.symptomDao.watchAll().map(_mapRows);

  @override
  Future<void> replaceForDate(DateTime date, Map<String, int> desired) async {
    final day = DateUtilsLocal.dateOnly(date);
    await _db.transaction(() async {
      final existing = await _db.symptomDao.listForDate(day);
      final keep = <String>{};
      for (final row in existing) {
        final want = desired[row.symptomId];
        if (want != null && keep.add(row.symptomId)) {
          // Same symptom: change it in place so its id and note survive.
          if (want != row.severity) {
            await _db.symptomDao.setSeverity(row.id, want);
          }
          continue;
        }
        await _db.symptomDao.deleteById(row.id);
      }
      for (final e in desired.entries) {
        if (keep.contains(e.key)) continue;
        await _db.symptomDao.add(
          SymptomLogsCompanion(
            id: Value(const Uuid().v4()),
            date: Value(day),
            symptomId: Value(e.key),
            severity: Value(e.value),
          ),
        );
      }
    });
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
