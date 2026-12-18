import 'package:flow_safe/data/local_db/date_utils_local.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ISO calendar dates', () {
    test('round-trips through YYYY-MM-DD', () {
      final d = DateTime(2026, 3, 9);
      expect(DateUtilsLocal.toIsoDate(d), '2026-03-09');
      expect(DateUtilsLocal.fromIsoDate('2026-03-09'), d);
    });

    test('drops any time of day', () {
      expect(
        DateUtilsLocal.toIsoDate(DateTime(2026, 12, 31, 23, 59)),
        '2026-12-31',
      );
    });

    test('rejects malformed and impossible dates', () {
      for (final bad in ['2026-3-9', '2026-02-30', '2026-13-01', '', 'x']) {
        expect(
          () => DateUtilsLocal.fromIsoDate(bad),
          throwsFormatException,
          reason: bad,
        );
      }
    });

    test('ISO strings sort in calendar order', () {
      final days = [
        DateTime(2026, 10, 2),
        DateTime(2026, 9, 30),
        DateTime(2025, 12, 31),
      ];
      final sorted = days.map(DateUtilsLocal.toIsoDate).toList()..sort();
      expect(sorted, ['2025-12-31', '2026-09-30', '2026-10-02']);
    });
  });

  group('day arithmetic', () {
    test('daysBetween counts calendar days across a year boundary', () {
      expect(
        DateUtilsLocal.daysBetween(
          DateTime(2025, 12, 30),
          DateTime(2026, 1, 2),
        ),
        3,
      );
    });

    test('every day of a year is exactly one day apart', () {
      // Covers both daylight-saving transitions in whatever zone runs this.
      var d = DateTime(2026);
      for (var i = 0; i < 366; i++) {
        final next = DateUtilsLocal.addDays(d, 1);
        expect(DateUtilsLocal.daysBetween(d, next), 1);
        expect(next.hour, 0);
        d = next;
      }
    });

    test('day numbers round-trip', () {
      final d = DateTime(2026, 3, 29);
      expect(DateUtilsLocal.fromDayNumber(DateUtilsLocal.dayNumber(d)), d);
    });
  });

  group('legacy v2 timestamps', () {
    int seconds(DateTime local) => local.millisecondsSinceEpoch ~/ 1000;

    test('local midnight maps to the same day', () {
      expect(
        DateUtilsLocal.fromLegacyUnixSeconds(seconds(DateTime(2026, 5, 4))),
        DateTime(2026, 5, 4),
      );
    });

    test('a midnight written in another zone rounds to the intended day', () {
      // Written 5h ahead: reads as 19:00 the evening before.
      expect(
        DateUtilsLocal.fromLegacyUnixSeconds(seconds(DateTime(2026, 5, 3, 19))),
        DateTime(2026, 5, 4),
      );
      // Written 5h behind: reads as 05:00 the same day.
      expect(
        DateUtilsLocal.fromLegacyUnixSeconds(seconds(DateTime(2026, 5, 4, 5))),
        DateTime(2026, 5, 4),
      );
    });
  });
}
