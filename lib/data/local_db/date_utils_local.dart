/// Helpers for normalizing `DateTime` values that represent calendar days.
///
/// All persisted `date` columns are stored as midnight-local. Always pass
/// values through [DateUtilsLocal.dateOnly] before reading or writing.
class DateUtilsLocal {
  const DateUtilsLocal._();

  /// Returns the local midnight at the start of [d]'s calendar day.
  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Inclusive start of the month containing [d] (midnight-local).
  static DateTime startOfMonth(DateTime d) => DateTime(d.year, d.month);

  /// Inclusive end of the month containing [d] (last day, midnight-local).
  static DateTime endOfMonth(DateTime d) => DateTime(d.year, d.month + 1, 0);

  /// Whole number of days between two date-only values.
  static int daysBetween(DateTime a, DateTime b) {
    final from = dateOnly(a);
    final to = dateOnly(b);
    return to.difference(from).inDays;
  }
}
