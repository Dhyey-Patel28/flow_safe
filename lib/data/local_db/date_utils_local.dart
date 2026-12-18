/// Helpers for `DateTime` values that represent calendar days.
///
/// In memory a calendar day is a local-midnight `DateTime`; on disk it is an
/// ISO-8601 `YYYY-MM-DD` string (see [toIsoDate]) so a stored day never moves
/// when the device changes time zone.
///
/// Day arithmetic goes through UTC day numbers. Subtracting two local
/// midnights is wrong across daylight-saving changes (a 23-hour day gives
/// `inDays == 0`), and adding `Duration(days: 1)` to a local midnight can
/// land on 23:00 of the same day.
class DateUtilsLocal {
  const DateUtilsLocal._();

  static const _msPerDay = Duration.millisecondsPerDay;

  /// Returns the local midnight at the start of [d]'s calendar day.
  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Inclusive start of the month containing [d] (midnight-local).
  static DateTime startOfMonth(DateTime d) => DateTime(d.year, d.month);

  /// Inclusive end of the month containing [d] (last day, midnight-local).
  static DateTime endOfMonth(DateTime d) => DateTime(d.year, d.month + 1, 0);

  /// Days since 1970-01-01 for [d]'s calendar day, independent of time zone
  /// and daylight saving.
  static int dayNumber(DateTime d) =>
      DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/ _msPerDay;

  /// Local midnight for a value produced by [dayNumber].
  static DateTime fromDayNumber(int day) {
    final utc = DateTime.fromMillisecondsSinceEpoch(
      day * _msPerDay,
      isUtc: true,
    );
    return DateTime(utc.year, utc.month, utc.day);
  }

  /// [d]'s calendar day shifted by [days] (may be negative).
  static DateTime addDays(DateTime d, int days) =>
      DateTime(d.year, d.month, d.day + days);

  /// Whole calendar days from [a] to [b].
  static int daysBetween(DateTime a, DateTime b) => dayNumber(b) - dayNumber(a);

  /// `YYYY-MM-DD` for [d]'s calendar day.
  static String toIsoDate(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  static final _isoDate = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

  /// Parses a strict `YYYY-MM-DD` string into local midnight.
  ///
  /// Throws [FormatException] for anything else, including impossible dates
  /// such as `2026-02-30`, so corrupt values are never silently shifted.
  static DateTime fromIsoDate(String value) {
    final match = _isoDate.firstMatch(value);
    if (match == null) {
      throw FormatException('Not a YYYY-MM-DD date', value);
    }
    final y = int.parse(match.group(1)!);
    final m = int.parse(match.group(2)!);
    final d = int.parse(match.group(3)!);
    final result = DateTime(y, m, d);
    if (result.year != y || result.month != m || result.day != d) {
      throw FormatException('Impossible calendar date', value);
    }
    return result;
  }

  /// Converts a schema-v2 day value (Unix seconds of a local midnight) into
  /// a calendar day.
  ///
  /// If the device's time zone changed after the value was written, the
  /// stored instant no longer lands on local midnight. Rounding to the
  /// nearest local midnight recovers the intended day for any offset change
  /// smaller than 12 hours.
  static DateTime fromLegacyUnixSeconds(int seconds) {
    final local = DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
    final shifted = local.add(const Duration(hours: 12));
    return DateTime(shifted.year, shifted.month, shifted.day);
  }
}
