import 'package:drift/drift.dart';

/// One row per logged calendar day. Stored as midnight-local DateTime.
/// `date` is unique so we always have a single canonical entry per day.
@DataClassName('CycleDayLogRow')
class CycleDayLogs extends Table {
  TextColumn get id => text()();
  DateTimeColumn get date => dateTime().unique()();
  TextColumn get flowLevel => text().named('flow_level')();
  IntColumn get painLevel => integer().named('pain_level').nullable()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime().named('created_at')();
  DateTimeColumn get updatedAt => dateTime().named('updated_at')();

  @override
  Set<Column> get primaryKey => {id};
}
