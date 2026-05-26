import 'dart:async';

import '../local_db/date_utils_local.dart';
import '../models/symptom_log.dart';
import '../repositories/symptom_repository.dart';

class InMemorySymptomRepository implements SymptomRepository {
  final List<SymptomLog> _logs = [];
  final StreamController<void> _changes = StreamController<void>.broadcast();

  void _emit() => _changes.add(null);

  List<SymptomLog> _forDate(DateTime date) {
    final key = DateUtilsLocal.dateOnly(date);
    return _logs
        .where((s) => DateUtilsLocal.dateOnly(s.date) == key)
        .toList(growable: false);
  }

  @override
  Stream<List<SymptomLog>> watchForDate(DateTime date) {
    late final StreamController<List<SymptomLog>> controller;
    void push() => controller.add(_forDate(date));
    controller = StreamController<List<SymptomLog>>(
      onListen: () {
        push();
        controller.addStream(_changes.stream.map((_) => _forDate(date)));
      },
    );
    return controller.stream;
  }

  @override
  Future<List<SymptomLog>> listForDate(DateTime date) async => _forDate(date);

  @override
  Future<void> add(SymptomLog log) async {
    _logs.add(
      SymptomLog(
        id: log.id,
        date: DateUtilsLocal.dateOnly(log.date),
        symptomId: log.symptomId,
        severity: log.severity,
        note: log.note,
      ),
    );
    _emit();
  }

  @override
  Future<void> deleteById(String id) async {
    _logs.removeWhere((s) => s.id == id);
    _emit();
  }

  Future<void> dispose() async {
    await _changes.close();
  }
}
