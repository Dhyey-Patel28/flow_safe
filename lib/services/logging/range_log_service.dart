import 'package:uuid/uuid.dart';

import '../../data/local_db/date_utils_local.dart';
import '../../data/models/cycle_day_log.dart';
import '../../data/models/flow_level.dart';
import '../../data/repositories/cycle_log_repository.dart';

/// What happened when a run of days was logged at once.
class RangeLogResult {
  const RangeLogResult({required this.added, required this.skipped});

  final int added;

  /// Days that already had an entry. They are never changed.
  final int skipped;
}

/// Logs the same flow level on every day from [start] to [end], for catching
/// up on a period that was not logged day by day. A day that already has an
/// entry is left exactly as it is.
class RangeLogService {
  const RangeLogService({required CycleLogRepository repository})
    : _repo = repository;

  final CycleLogRepository _repo;

  static const maxDays = 14;

  /// Throws [ArgumentError] for an end before the start, a range over
  /// [maxDays], or any day after [today].
  Future<RangeLogResult> logRange({
    required DateTime start,
    required DateTime end,
    required FlowLevel level,
    required DateTime today,
  }) async {
    final from = DateUtilsLocal.dateOnly(start);
    final to = DateUtilsLocal.dateOnly(end);
    if (to.isBefore(from)) {
      throw ArgumentError('The last day is before the first day.');
    }
    if (to.isAfter(DateUtilsLocal.dateOnly(today))) {
      throw ArgumentError('Future days can\'t be logged yet.');
    }
    final days = DateUtilsLocal.daysBetween(from, to) + 1;
    if (days > maxDays) {
      throw ArgumentError('Pick $maxDays days or fewer.');
    }
    var added = 0;
    var skipped = 0;
    final now = DateTime.now();
    for (var i = 0; i < days; i++) {
      final day = DateTime(from.year, from.month, from.day + i);
      final saved = await _repo.insertIfDayIsFree(
        CycleDayLog(
          id: const Uuid().v4(),
          date: day,
          flowLevel: level,
          createdAt: now,
          updatedAt: now,
        ),
      );
      saved ? added++ : skipped++;
    }
    return RangeLogResult(added: added, skipped: skipped);
  }
}
