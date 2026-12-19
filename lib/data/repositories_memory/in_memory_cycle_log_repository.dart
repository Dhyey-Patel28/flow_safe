import 'dart:async';

import '../local_db/date_utils_local.dart';
import '../models/cycle_day_log.dart';
import '../repositories/cycle_log_repository.dart';

/// In-memory implementation of [CycleLogRepository]. Used by widget/unit
/// tests and as a fallback when the on-disk database can't be opened.
class InMemoryCycleLogRepository implements CycleLogRepository {
  final Map<DateTime, CycleDayLog> _byDate = {};
  final StreamController<void> _changes = StreamController<void>.broadcast();

  void _emit() => _changes.add(null);

  Stream<T> _watch<T>(T Function() compute) {
    late final StreamController<T> controller;
    void push() => controller.add(compute());
    controller = StreamController<T>(
      onListen: () {
        push();
        controller.addStream(_changes.stream.map((_) => compute()));
      },
    );
    return controller.stream;
  }

  List<CycleDayLog> _sortedAsc() {
    final list = _byDate.values.toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    return list;
  }

  @override
  Stream<List<CycleDayLog>> watchAll() => _watch(_sortedAsc);

  @override
  Stream<List<CycleDayLog>> watchBetween(
    DateTime start,
    DateTime endInclusive,
  ) {
    final s = DateUtilsLocal.dateOnly(start);
    final e = DateUtilsLocal.dateOnly(endInclusive);
    return _watch(
      () => _sortedAsc()
          .where((log) => !log.date.isBefore(s) && !log.date.isAfter(e))
          .toList(growable: false),
    );
  }

  @override
  Stream<List<CycleDayLog>> watchMonth(DateTime anyDayInMonth) {
    return watchBetween(
      DateUtilsLocal.startOfMonth(anyDayInMonth),
      DateUtilsLocal.endOfMonth(anyDayInMonth),
    );
  }

  @override
  Stream<CycleDayLog?> watchForDate(DateTime date) {
    final key = DateUtilsLocal.dateOnly(date);
    return _watch(() => _byDate[key]);
  }

  @override
  Future<List<CycleDayLog>> recent({int limit = 10}) async {
    final list = _sortedAsc().reversed.take(limit).toList(growable: false);
    return list;
  }

  @override
  Future<List<CycleDayLog>> all() async => _sortedAsc();

  @override
  Future<bool> insertIfDayIsFree(CycleDayLog log) async {
    if (_byDate.containsKey(DateUtilsLocal.dateOnly(log.date))) return false;
    await upsert(log);
    return true;
  }

  @override
  Future<int> insertManyIfFree(List<CycleDayLog> logs) async {
    var added = 0;
    for (final log in logs) {
      if (await insertIfDayIsFree(log)) added++;
    }
    return added;
  }

  @override
  Future<void> upsert(CycleDayLog log) async {
    final key = DateUtilsLocal.dateOnly(log.date);
    _byDate[key] = CycleDayLog(
      id: log.id,
      date: key,
      flowLevel: log.flowLevel,
      painLevel: log.painLevel,
      note: log.note,
      createdAt: log.createdAt,
      updatedAt: log.updatedAt,
    );
    _emit();
  }

  @override
  Future<void> deleteForDate(DateTime date) async {
    _byDate.remove(DateUtilsLocal.dateOnly(date));
    _emit();
  }

  Future<void> dispose() async {
    await _changes.close();
  }
}
