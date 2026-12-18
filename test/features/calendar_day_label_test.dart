import 'package:flow_safe/data/models/cycle_day_log.dart';
import 'package:flow_safe/data/models/flow_level.dart';
import 'package:flow_safe/features/calendar/presentation/calendar_screen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  CycleDayLog log({FlowLevel? flow, int? pain, String? note}) => CycleDayLog(
    id: 'a',
    date: DateTime(2026, 6, 3),
    flowLevel: flow,
    painLevel: pain,
    note: note,
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  );

  test('days with pain or a note are not called "not logged"', () {
    expect(calendarDayLabel('June 3', log(pain: 4)), 'June 3, pain 4 of 10');
    expect(calendarDayLabel('June 3', log(note: 'x')), 'June 3, has a note');
    expect(hasLoggedContent(log(pain: 0)), isTrue);
  });

  test('flow, pain and note are all announced', () {
    expect(
      calendarDayLabel(
        'June 3',
        log(flow: FlowLevel.heavy, pain: 6, note: 'x'),
      ),
      'June 3, Heavy, pain 6 of 10, has a note',
    );
  });

  test('the note text itself is never read aloud', () {
    final label = calendarDayLabel('June 3', log(note: 'private words'));
    expect(label.contains('private'), isFalse);
  });

  test('empty or blank entries count as not logged', () {
    expect(calendarDayLabel('June 3', null), 'June 3, not logged');
    expect(calendarDayLabel('June 3', log(note: '  ')), 'June 3, not logged');
  });
}
