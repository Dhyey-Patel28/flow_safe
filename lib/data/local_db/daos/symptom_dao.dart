import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/symptom_logs.dart';

part 'symptom_dao.g.dart';

@DriftAccessor(tables: [SymptomLogs])
class SymptomDao extends DatabaseAccessor<AppDatabase> with _$SymptomDaoMixin {
  SymptomDao(super.db);

  Stream<List<SymptomLogRow>> watchForDate(DateTime date) {
    return (select(
      symptomLogs,
    )..where((t) => t.date.equalsValue(date))).watch();
  }

  Stream<List<SymptomLogRow>> watchAll() => select(symptomLogs).watch();

  Future<List<SymptomLogRow>> listForDate(DateTime date) {
    return (select(symptomLogs)..where((t) => t.date.equalsValue(date))).get();
  }

  Future<int> add(SymptomLogsCompanion entry) {
    return into(symptomLogs).insert(entry);
  }

  Future<int> setSeverity(String id, int severity) {
    return (update(symptomLogs)..where((t) => t.id.equals(id))).write(
      SymptomLogsCompanion(severity: Value(severity)),
    );
  }

  Future<int> deleteById(String id) {
    return (delete(symptomLogs)..where((t) => t.id.equals(id))).go();
  }

  Future<int> deleteAll() {
    return delete(symptomLogs).go();
  }
}
