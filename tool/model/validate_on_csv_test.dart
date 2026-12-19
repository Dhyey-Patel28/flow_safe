// Offline check of FlowSafe's prediction on a public cycle dataset.
//
// Run (PowerShell):
//   $env:CYCLE_CSV = "C:\path\CrMcyclelength_share.csv"
//   flutter test tool/model/validate_on_csv_test.dart
//
// The CSV is NOT part of this repository (licence CC BY-NC 3.0: Stanford &
// Najmabadi, University of Utah, doi:10.7278/S50d-4gxs-s4hj) and nothing from
// it ships in the app. This only measures how often the estimated window
// contained the next logged start. Per person, each start is predicted only
// from that person's earlier starts. Skipped when CYCLE_CSV is not set.
import 'dart:io';

import 'package:flow_safe/data/models/cycle_day_log.dart';
import 'package:flow_safe/data/models/cycle_prediction.dart';
import 'package:flow_safe/data/models/flow_level.dart';
import 'package:flow_safe/services/predictions/prediction_service.dart';
import 'package:flutter_test/flutter_test.dart';

DateTime _date(String s) {
  final p = s.split('/');
  var y = int.parse(p[2]);
  y += y >= 80 ? 1900 : 2000;
  return DateTime(y, int.parse(p[0]), int.parse(p[1]));
}

CycleDayLog _log(DateTime d) => CycleDayLog(
  id: d.toIso8601String(),
  date: d,
  flowLevel: FlowLevel.medium,
  createdAt: d,
  updatedAt: d,
);

void main() {
  final path = Platform.environment['CYCLE_CSV'];
  test(
    'window coverage on a public dataset',
    () {
      final starts = <String, List<DateTime>>{};
      for (final line in File(path!).readAsLinesSync().skip(1)) {
        final c = line.split(',');
        if (c.length < 7) continue;
        starts
            .putIfAbsent(c[0].replaceAll('\uFEFF', ''), () => [])
            .add(_date(c[3]));
      }
      final stats = <String, List<num>>{};
      void add(String b, bool hit, int width, int err) {
        final s = stats.putIfAbsent(b, () => [0, 0, 0, 0]);
        s[0] += hit ? 1 : 0;
        s[1] += 1;
        s[2] += width;
        s[3] += err;
      }

      for (final e in starts.entries) {
        final s = e.value..sort();
        for (var k = 1; k < s.length; k++) {
          final history = s.sublist(0, k);
          final actual = s[k];
          if (actual.difference(history.last).inDays > 60) continue;
          final today = history.last.add(const Duration(days: 6));
          final outcome = PredictionService(clock: () => today).predict([
            for (final d in history)
              for (var i = 0; i < 4; i++) _log(d.add(Duration(days: i))),
          ]);
          DateTime ws, we;
          if (outcome is CyclePrediction) {
            ws = outcome.windowStart;
            we = outcome.windowEnd;
          } else if (outcome is PopulationEstimate) {
            ws = outcome.windowStart;
            we = outcome.windowEnd;
          } else {
            continue;
          }
          final hit = !actual.isBefore(ws) && !actual.isAfter(we);
          final width = we.difference(ws).inDays + 1;
          final centre = ws.add(Duration(days: (width - 1) ~/ 2));
          final err = actual.difference(centre).inDays.abs();
          final cycles = history.length - 1;
          final bucket = cycles == 0
              ? '0 cycles (population only)'
              : cycles <= 2
              ? '1-2 cycles'
              : cycles <= 4
              ? '3-4 cycles'
              : '5+ cycles';
          add(bucket, hit, width, err);
          add('all', hit, width, err);
        }
      }
      for (final b in [
        '0 cycles (population only)',
        '1-2 cycles',
        '3-4 cycles',
        '5+ cycles',
        'all',
      ]) {
        final s = stats[b];
        if (s == null) continue;
        // ignore: avoid_print
        print(
          '$b: n=${s[1]}, window held the next start '
          '${(100 * s[0] / s[1]).toStringAsFixed(1)}%, '
          'mean width ${(s[2] / s[1]).toStringAsFixed(1)} d, '
          'mean centre error ${(s[3] / s[1]).toStringAsFixed(1)} d',
        );
      }
    },
    skip: path == null ? 'set CYCLE_CSV to run' : false,
  );
}
