import 'package:flow_safe/data/models/flow_level.dart';
import 'package:flow_safe/services/predictions/cycle_notes_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../_fixtures.dart';

void main() {
  const svc = CycleNotesService();
  final first = DateTime(2025, 1, 6);

  List<CycleNote> notes(List<int> cycles, {int daysAfterLast = 10}) {
    final total = cycles.fold(0, (a, b) => a + b);
    final today = DateTime(
      first.year,
      first.month,
      first.day + total + daysAfterLast,
    );
    return svc.notesFor(periodsWithCycles(first, cycles), today: today);
  }

  List<CycleNoteKind> kinds(List<int> cycles) => [
    for (final n in notes(cycles)) n.kind,
  ];

  test('no notes until there are three cycles', () {
    expect(kinds([28, 29]), isEmpty);
  });

  test('steady cycles within every limit get the only reassuring note', () {
    expect(kinds([28, 30, 27, 29]), [CycleNoteKind.withinRanges]);
  });

  test('one cycle outside the range is never hidden by the median', () {
    expect(kinds([23, 28, 30]), [CycleNoteKind.shortCycles]);
    expect(kinds([32, 36, 40]), [CycleNoteKind.longCycles]);
    expect(notes([32, 36, 40]).single.body, contains('1 of your last 3'));
  });

  test('variation FIGO allows only for some ages is not called regular', () {
    expect(kinds([24, 28, 33]), [CycleNoteKind.summary]);
  });

  test('variation beyond every age limit is noted', () {
    expect(kinds([25, 36, 28]), contains(CycleNoteKind.variable));
  });

  test('only the last six cycles count', () {
    expect(kinds([45, 45, 45, 28, 28, 28, 28, 28, 28]), [
      CycleNoteKind.withinRanges,
    ]);
  });

  test('cycles older than a year are ignored', () {
    expect(notes([28, 29, 30], daysAfterLast: 400), isEmpty);
  });

  test('notes never claim a diagnosis', () {
    for (final cycles in [
      [42, 45, 41],
      [21, 22, 20],
      [24, 36, 28],
      [28, 29, 28],
    ]) {
      for (final n in notes(cycles)) {
        final text = n.body.toLowerCase();
        expect(text, isNot(contains('diagnos')));
        expect(text, isNot(contains('you have')));
        expect(text, isNot(contains('normal')));
      }
    }
  });

  test('a start less than 10 days after the last is never hidden', () {
    // Three regular cycles, then bleeding again 7 days after the last
    // start, with "No flow" logged in between so it counts as a new start.
    final logs = periodsWithCycles(first, [28, 28, 28]);
    final last = DateTime(first.year, first.month, first.day + 84);
    logs
      ..add(
        logFor(last.add(const Duration(days: 4)), flowLevel: FlowLevel.none),
      )
      ..add(
        logFor(last.add(const Duration(days: 5)), flowLevel: FlowLevel.none),
      )
      ..addAll(consecutiveFlow(last.add(const Duration(days: 7)), 3));
    final result = svc.notesFor(
      logs,
      today: last.add(const Duration(days: 12)),
    );
    final k = [for (final n in result) n.kind];
    expect(k, contains(CycleNoteKind.closeTogether));
    expect(k, isNot(contains(CycleNoteKind.withinRanges)));
  });

  test('regular cycles are described against FIGO ages 18 to 45', () {
    expect(notes([28, 29, 28]).single.body, contains('18 to 45'));
  });
}
