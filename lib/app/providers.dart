import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/local_db/app_database.dart';
import '../data/local_db/date_utils_local.dart';
import '../data/models/app_settings.dart';
import '../data/models/cycle_day_log.dart';
import '../data/models/cycle_prediction.dart';
import '../data/repositories/cycle_log_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../data/repositories/symptom_repository.dart';
import '../services/predictions/cycle_stats_service.dart';
import '../services/predictions/prediction_service.dart';

/// The on-disk Drift database. Disposed when the [ProviderScope] is torn down.
final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final cycleLogRepositoryProvider = Provider<CycleLogRepository>((ref) {
  return DriftCycleLogRepository(ref.watch(databaseProvider));
});

final symptomRepositoryProvider = Provider<SymptomRepository>((ref) {
  return DriftSymptomRepository(ref.watch(databaseProvider));
});

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return DriftSettingsRepository(ref.watch(databaseProvider));
});

final cycleStatsServiceProvider = Provider<CycleStatsService>((ref) {
  return const CycleStatsService();
});

final predictionServiceProvider = Provider<PredictionService>((ref) {
  return PredictionService(stats: ref.watch(cycleStatsServiceProvider));
});

final appSettingsProvider = StreamProvider<AppSettings>((ref) {
  return ref.watch(settingsRepositoryProvider).watch();
});

/// All cycle day logs (ascending). Backs both stats and prediction.
final allCycleLogsProvider = StreamProvider<List<CycleDayLog>>((ref) {
  return ref.watch(cycleLogRepositoryProvider).watchAll();
});

/// Logs falling within [anyDayInMonth]'s month, ascending.
final cycleLogsForMonthProvider =
    StreamProvider.family<List<CycleDayLog>, DateTime>((ref, anyDayInMonth) {
      return ref
          .watch(cycleLogRepositoryProvider)
          .watchMonth(DateUtilsLocal.startOfMonth(anyDayInMonth));
    });

/// Single log for a calendar day (or `null` if not logged).
final cycleLogForDateProvider = StreamProvider.family<CycleDayLog?, DateTime>((
  ref,
  date,
) {
  return ref
      .watch(cycleLogRepositoryProvider)
      .watchForDate(DateUtilsLocal.dateOnly(date));
});

/// Most-recent N logs in descending date order.
final recentCycleLogsProvider = FutureProvider.family<List<CycleDayLog>, int>((
  ref,
  limit,
) {
  // Re-fetch whenever any log changes.
  ref.watch(allCycleLogsProvider);
  return ref.watch(cycleLogRepositoryProvider).recent(limit: limit);
});

/// UI-friendly aggregate computed by [CycleStatsService] from history.
class CycleStatsSnapshot {
  const CycleStatsSnapshot({
    required this.averageCycleLength,
    required this.averagePeriodDuration,
    required this.completedCycles,
    required this.totalPeriods,
    required this.confidence,
  });

  final double? averageCycleLength;
  final double? averagePeriodDuration;
  final int completedCycles;
  final int totalPeriods;
  final PredictionConfidence confidence;

  bool get hasEnoughData => completedCycles >= 1;

  factory CycleStatsSnapshot.from(
    List<CycleDayLog> logs,
    CycleStatsService svc,
  ) {
    final completed = svc.cycleLengths(logs).length;
    return CycleStatsSnapshot(
      averageCycleLength: svc.averageCycleLength(logs),
      averagePeriodDuration: svc.averagePeriodDuration(logs),
      completedCycles: completed,
      totalPeriods: svc.periodStartDates(logs).length,
      confidence: svc.confidenceFor(completed),
    );
  }
}

final cycleStatsProvider = Provider<AsyncValue<CycleStatsSnapshot>>((ref) {
  final logs = ref.watch(allCycleLogsProvider);
  final svc = ref.watch(cycleStatsServiceProvider);
  return logs.whenData((list) => CycleStatsSnapshot.from(list, svc));
});

final predictionProvider = Provider<AsyncValue<CyclePrediction>>((ref) {
  final logs = ref.watch(allCycleLogsProvider);
  final svc = ref.watch(predictionServiceProvider);
  return logs.whenData((list) => svc.predictNextPeriodWindow(list));
});

/// Day number within the current cycle (1-based), or `null` if no period has
/// been logged yet or the most recent start is in the future.
final currentCycleDayProvider = Provider<AsyncValue<int?>>((ref) {
  final logs = ref.watch(allCycleLogsProvider);
  final stats = ref.watch(cycleStatsServiceProvider);
  return logs.whenData((list) {
    final starts = stats.periodStartDates(list);
    if (starts.isEmpty) return null;
    final today = DateUtilsLocal.dateOnly(DateTime.now());
    final last = starts.last;
    final delta = today.difference(last).inDays;
    if (delta < 0) return null;
    return delta + 1;
  });
});
