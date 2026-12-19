import 'package:flow_safe/data/models/flow_level.dart';
import 'package:flow_safe/data/models/symptom_log.dart';
import 'package:flow_safe/services/export/appointment_summary_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../_fixtures.dart';

void main() {
  const service = AppointmentSummaryService();
  final first = DateTime(2025, 1, 6);
  final logs = [
    ...periodsWithCycles(first, [28, 30, 27]),
    logFor(
      DateTime(2025, 1, 7),
      flowLevel: FlowLevel.heavy,
      painLevel: 8,
      note: 'private thing',
    ),
  ];
  final symptoms = [
    SymptomLog(
      id: '1',
      date: DateTime(2025, 1, 6),
      symptomId: 'cramps',
      severity: 3,
    ),
    SymptomLog(
      id: '2',
      date: DateTime(2025, 2, 3),
      symptomId: 'cramps',
      severity: 1,
    ),
  ];
  final range = (DateTime(2025, 1, 1), DateTime(2025, 6, 30));

  test('summarises only what was logged', () {
    final text = service.build(
      logs: logs,
      symptoms: symptoms,
      start: range.$1,
      end: range.$2,
    );
    expect(text, contains('Days between logged starts: 28, 30, 27'));
    expect(text, contains('Highest: 8'));
    expect(text, contains('Cramps: 2 days, strongest strong'));
    expect(text, contains('not a diagnosis'));
  });

  test('notes are left out unless asked for', () {
    final without = service.build(
      logs: logs,
      symptoms: symptoms,
      start: range.$1,
      end: range.$2,
    );
    expect(without, isNot(contains('private thing')));
    final withNotes = service.build(
      logs: logs,
      symptoms: symptoms,
      start: range.$1,
      end: range.$2,
      includeNotes: true,
    );
    expect(withNotes, contains('private thing'));
  });

  test('days outside the range are excluded', () {
    final text = service.build(
      logs: logs,
      symptoms: symptoms,
      start: DateTime(2025, 6, 1),
      end: DateTime(2025, 6, 30),
    );
    expect(text, contains('No symptoms logged'));
    expect(text, contains('Not enough logged cycles'));
  });
}
