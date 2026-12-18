import 'package:drift/drift.dart';

import '../converters.dart';

/// One row per logged calendar day. `date` is unique so there is a single
/// canonical entry per day.
///
/// A day with no row was not logged; that is different from a row whose
/// `flow_level` is `none` (the person recorded "no flow"). `flow_level` is
/// null when only pain or a note was recorded for the day.
@DataClassName('CycleDayLogRow')
class CycleDayLogs extends Table {
  TextColumn get id => text()();
  TextColumn get date => text().map(const CalendarDateConverter()).unique()();
  TextColumn get flowLevel => text().named('flow_level').nullable()();
  IntColumn get painLevel => integer().named('pain_level').nullable()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime().named('created_at')();
  DateTimeColumn get updatedAt => dateTime().named('updated_at')();

  @override
  Set<Column> get primaryKey => {id};
}
