import 'package:drift/drift.dart';

import '../converters.dart';

/// Multiple symptoms can be logged per day, so this table is unbounded by
/// `date`. The schema is in place even though the symptom logging UI is not
/// built yet.
@DataClassName('SymptomLogRow')
@TableIndex(name: 'symptom_logs_date_idx', columns: {#date})
class SymptomLogs extends Table {
  TextColumn get id => text()();
  TextColumn get date => text().map(const CalendarDateConverter())();
  TextColumn get symptomId => text().named('symptom_id')();
  IntColumn get severity => integer()();
  TextColumn get note => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
