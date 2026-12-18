import 'package:drift/drift.dart';

import 'date_utils_local.dart';

/// Stores a calendar day as `YYYY-MM-DD` text. Dart-side values are
/// local-midnight `DateTime`s; any time-of-day component is dropped.
///
/// ISO dates sort lexicographically in calendar order, so range queries can
/// compare the stored strings directly.
class CalendarDateConverter extends TypeConverter<DateTime, String> {
  const CalendarDateConverter();

  @override
  DateTime fromSql(String fromDb) => DateUtilsLocal.fromIsoDate(fromDb);

  @override
  String toSql(DateTime value) => DateUtilsLocal.toIsoDate(value);
}
