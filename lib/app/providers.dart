import 'dart:async';
import 'dart:math' as math;

import 'package:drift/drift.dart' show LazyDatabase;
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../data/local_db/app_database.dart';
import '../data/local_db/database_encryption.dart';
import '../data/local_db/database_location.dart';
import '../data/local_db/date_utils_local.dart';
import '../data/models/app_settings.dart';
import '../data/models/cycle_day_log.dart';
import '../data/models/cycle_prediction.dart';
import '../data/repositories/cycle_log_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../data/models/symptom_log.dart';
import '../data/repositories/symptom_repository.dart';
import '../services/backup/backup_service.dart';
import '../services/backup/data_transfer_service.dart';
import '../services/backup/user_file_access.dart';
import '../services/predictions/cycle_notes_service.dart';
import '../services/predictions/cycle_stats_service.dart';
import '../services/notifications/reminder_service.dart';
import '../services/predictions/history_review_service.dart';
import '../services/predictions/personal_patterns_service.dart';
import '../services/predictions/prediction_service.dart';
import '../services/predictions/track_record_service.dart';
import '../services/recovery/recovery_service.dart';
import '../services/security/app_lock_service.dart';
import '../services/security/biometric_auth.dart';
import '../services/security/data_deletion_service.dart';
import '../services/security/local_biometric_auth.dart';
import '../services/security/secure_key_service.dart';

/// The encrypted on-disk Drift database. Disposed when the [ProviderScope]
/// is torn down or the provider is invalidated (e.g. after deleting all
/// data, which also destroys the key).
/// Runs several writes as one unit: all of them are kept, or none. Tests
/// replace it with a plain call.
typedef AtomicRunner = Future<T> Function<T>(Future<T> Function() action);

final atomicRunnerProvider = Provider<AtomicRunner>(
  (ref) =>
      <T>(Future<T> Function() action) =>
          ref.read(databaseProvider).transaction(action),
);

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase(
    ref.watch(deviceKeyStoreProvider),
    appLock: ref.watch(appLockStoreProvider),
    // An interrupted "Delete all data" that finishes at launch also stops
    // the daily reminder.
    onResumedDeletion: () => ref.read(reminderServiceProvider).disable(),
  );
  ref.onDispose(() => db.close().catchError((_) {}));
  return db;
});

/// Platform key storage for the database key (Android Keystore / iOS
/// Keychain). Overridden with [InMemoryDeviceKeyStore] in tests.
final deviceKeyStoreProvider = Provider<DeviceKeyStore>((ref) {
  return SecureDeviceKeyStore();
});

final dataTransferServiceProvider = Provider<DataTransferService>((ref) {
  return DataTransferService(ref.watch(databaseProvider));
});

final backupServiceProvider = Provider<BackupService>((ref) {
  return BackupService(
    transfer: ref.watch(dataTransferServiceProvider),
    keyStore: ref.watch(deviceKeyStoreProvider),
    dataDirectory: flowSafeDataDirectory,
  );
});

/// The app lock's stored PIN hash. Overridden in tests.
final appLockStoreProvider = Provider<AppLockStore>((ref) {
  return SecureAppLockStore();
});

/// Fingerprint/face check, done by the operating system. Tests override it.
final biometricAuthProvider = Provider<BiometricAuth>((ref) {
  return LocalBiometricAuth();
});

final appLockServiceProvider = Provider<AppLockService>((ref) {
  return AppLockService(store: ref.watch(appLockStoreProvider));
});

/// The optional daily check-in reminder (off unless the person turns it on).
final reminderServiceProvider = Provider<ReminderService>(
  (ref) => LocalReminderService(),
);

/// Re-creates the reminder for the current time zone once per app start.
/// Does nothing if the reminder is off.
final reminderRefreshProvider = FutureProvider<void>(
  (ref) => ref.read(reminderServiceProvider).refresh(),
);

final dataDeletionServiceProvider = Provider<DataDeletionService>((ref) {
  return DataDeletionService(
    keyStore: ref.watch(deviceKeyStoreProvider),
    appLock: ref.watch(appLockStoreProvider),
    onCommitted: ref.watch(reminderServiceProvider).disable,
    dataDirectory: flowSafeDataDirectory,
    legacyDirectory: getApplicationDocumentsDirectory,
  );
});

/// Looks at, copies and sets aside files from an interrupted update. Uses
/// only folders and files, so it works while the database cannot open.
final recoveryServiceProvider = Provider<RecoveryService>((ref) {
  return RecoveryService(
    dataDirectory: flowSafeDataDirectory,
    legacyDirectory: getApplicationDocumentsDirectory,
  );
});

/// System save/open dialogs. Overridden with a fake in widget tests.
final userFileAccessProvider = Provider<UserFileAccess>((ref) {
  return const SystemFileAccess();
});

final cycleLogRepositoryProvider = Provider<CycleLogRepository>((ref) {
  return DriftCycleLogRepository(ref.watch(databaseProvider));
});

final symptomRepositoryProvider = Provider<SymptomRepository>((ref) {
  return DriftSymptomRepository(ref.watch(databaseProvider));
});

/// Every logged symptom, newest changes included.
final allSymptomLogsProvider = StreamProvider<List<SymptomLog>>((ref) {
  return ref.watch(symptomRepositoryProvider).watchAll();
});

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return DriftSettingsRepository(ref.watch(databaseProvider));
});

final cycleStatsServiceProvider = Provider<CycleStatsService>((ref) {
  return const CycleStatsService();
});

/// The app's startup gate.
///
/// Riverpod 3 retries failed providers automatically and reports "loading"
/// meanwhile, which kept the app on its splash screen when the database
/// could not be opened. Retrying here could never help anyway: Drift's
/// [LazyDatabase] keeps a failed open, so every retry hits the same error.
/// Temporary key-storage problems are retried inside the opening step
/// instead ([DatabaseEncryption.prepareWithRetry]); anything else shows the
/// explanation screen, whose "Try again" rebuilds the database.
final appSettingsProvider = StreamProvider<AppSettings>(
  (ref) => ref.watch(settingsRepositoryProvider).watch(),
  retry: (_, _) => null,
);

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
///
/// "Typical" values are medians so a single unusual cycle (or a forgotten
/// period) does not distort them.
class CycleStatsSnapshot {
  const CycleStatsSnapshot({
    required this.typicalCycleLength,
    required this.shortestCycle,
    required this.longestCycle,
    required this.typicalPeriodLength,
    required this.completedCycles,
    required this.totalPeriods,
  });

  final double? typicalCycleLength;
  final int? shortestCycle;
  final int? longestCycle;
  final double? typicalPeriodLength;
  final int completedCycles;
  final int totalPeriods;

  bool get hasEnoughData => completedCycles >= 1;

  factory CycleStatsSnapshot.from(
    List<CycleDayLog> logs,
    CycleStatsService svc, {
    DateTime? today,
  }) {
    final cycles = [
      for (final l in svc.countedCycleLengths(logs))
        if (l >= PredictionService.minPlausibleCycleDays) l,
    ];
    final recent = cycles.length > PredictionService.maxCyclesUsed
        ? cycles.sublist(cycles.length - PredictionService.maxCyclesUsed)
        : cycles;
    return CycleStatsSnapshot(
      typicalCycleLength: CycleStatsService.median(recent),
      shortestCycle: recent.isEmpty ? null : recent.reduce(math.min),
      longestCycle: recent.isEmpty ? null : recent.reduce(math.max),
      typicalPeriodLength: CycleStatsService.median(
        svc.countedPeriodLengths(logs, today: today),
      ),
      completedCycles: cycles.length,
      totalPeriods: svc.countedPeriods(logs, today: today).length,
    );
  }
}

/// Today's calendar date. It moves on at local midnight and is rechecked
/// whenever FlowSafe returns to the foreground, so estimates and "day of
/// cycle" never go stale while the app stays open.
final todayProvider = NotifierProvider<TodayNotifier, DateTime>(
  TodayNotifier.new,
);

class TodayNotifier extends Notifier<DateTime> {
  Timer? _midnight;

  @override
  DateTime build() {
    final listener = AppLifecycleListener(onResume: _refresh);
    ref.onDispose(() {
      _midnight?.cancel();
      listener.dispose();
    });
    _scheduleMidnight();
    return DateUtilsLocal.dateOnly(DateTime.now());
  }

  void _refresh() {
    final today = DateUtilsLocal.dateOnly(DateTime.now());
    if (today != state) state = today;
    _scheduleMidnight();
  }

  void _scheduleMidnight() {
    _midnight?.cancel();
    final now = DateTime.now();
    final next = DateTime(now.year, now.month, now.day + 1);
    _midnight = Timer(
      next.difference(now) + const Duration(seconds: 1),
      _refresh,
    );
  }
}

/// Logs up to and including today. Entries dated in the future (from an
/// import, or a changed clock) are kept and shown, but never feed
/// statistics, estimates or notes.
final pastCycleLogsProvider = Provider<AsyncValue<List<CycleDayLog>>>((ref) {
  final today = ref.watch(todayProvider);
  return ref
      .watch(allCycleLogsProvider)
      .whenData(
        (list) => [
          for (final l in list)
            if (!l.date.isAfter(today)) l,
        ],
      );
});

final cycleStatsProvider = Provider<AsyncValue<CycleStatsSnapshot>>((ref) {
  final logs = ref.watch(pastCycleLogsProvider);
  final svc = ref.watch(cycleStatsServiceProvider);
  final today = ref.watch(todayProvider);
  return logs.whenData(
    (list) => CycleStatsSnapshot.from(list, svc, today: today),
  );
});

final predictionProvider = Provider<AsyncValue<PredictionOutcome>>((ref) {
  final logs = ref.watch(pastCycleLogsProvider);
  final today = ref.watch(todayProvider);
  final svc = PredictionService(
    stats: ref.watch(cycleStatsServiceProvider),
    clock: () => today,
  );
  return logs.whenData(svc.predict);
});

/// How past estimates compared with what happened, from this phone's own
/// logs only.
final trackRecordProvider = Provider<AsyncValue<TrackRecord>>((ref) {
  final logs = ref.watch(pastCycleLogsProvider);
  final svc = TrackRecordService(stats: ref.watch(cycleStatsServiceProvider));
  return logs.whenData(svc.evaluate);
});

/// Factual notes comparing recent cycles with published ranges.
final cycleNotesProvider = Provider<AsyncValue<List<CycleNote>>>((ref) {
  final logs = ref.watch(pastCycleLogsProvider);
  final today = ref.watch(todayProvider);
  return logs.whenData(
    (list) => const CycleNotesService().notesFor(list, today: today),
  );
});

/// Patterns that repeat in this person's own logs (three finished periods
/// minimum). Empty until there is enough to say something honest.
final personalPatternsProvider = Provider<AsyncValue<List<PersonalPattern>>>((
  ref,
) {
  final logs = ref.watch(pastCycleLogsProvider);
  final symptoms = ref.watch(allSymptomLogsProvider);
  final today = ref.watch(todayProvider);
  final svc = PersonalPatternsService(
    stats: ref.watch(cycleStatsServiceProvider),
  );
  if (logs.isLoading || symptoms.isLoading) {
    return const AsyncValue.loading();
  }
  final l = logs.value;
  if (l == null) return AsyncValue.error(logs.error!, logs.stackTrace!);
  return AsyncValue.data(
    svc.analyze(l, symptoms.value ?? const [], today: today),
  );
});

/// At most one gentle suggestion for today, with the evidence behind it.
final todayRecommendationProvider = Provider<Recommendation?>((ref) {
  final patterns = ref.watch(personalPatternsProvider).value;
  final logs = ref.watch(pastCycleLogsProvider).value;
  if (patterns == null || patterns.isEmpty || logs == null) return null;
  final stats = ref.watch(cycleStatsServiceProvider);
  final today = ref.watch(todayProvider);
  final periods = stats.countedPeriods(logs, today: today);
  if (periods.isEmpty) return null;
  final last = periods.last;
  final inProgress = last.mayBeOngoing;
  final cycleDay = DateUtilsLocal.daysBetween(last.start, today) + 1;
  int? nextIn;
  final outcome = ref.watch(predictionProvider).value;
  if (outcome is CyclePrediction &&
      outcome.timing == PredictionTiming.upcoming) {
    nextIn = DateUtilsLocal.daysBetween(today, outcome.windowStart);
  }
  return const RecommendationService().forToday(
    patterns: patterns,
    cycleDay: cycleDay,
    periodInProgress: inProgress,
    nextStartIn: nextIn,
  );
});

/// Long stretches between logged period starts, so they can be explained.
final historyGapsProvider = Provider<AsyncValue<List<HistoryGap>>>((ref) {
  final logs = ref.watch(pastCycleLogsProvider);
  return logs.whenData((l) => const HistoryReviewService().gaps(l));
});

/// Day number within the current cycle (1-based), or `null` if no period has
/// been logged yet.
final currentCycleDayProvider = Provider<AsyncValue<int?>>((ref) {
  final logs = ref.watch(pastCycleLogsProvider);
  final stats = ref.watch(cycleStatsServiceProvider);
  final today = ref.watch(todayProvider);
  return logs.whenData((list) {
    final starts = stats.countedStartDates(list);
    if (starts.isEmpty) return null;
    return DateUtilsLocal.daysBetween(starts.last, today) + 1;
  });
});
