import '../../../services/haptics/haptics_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/flow_safe_colors.dart';
import '../../../app/flow_safe_tokens.dart';
import '../../../app/providers.dart';
import '../../../data/local_db/date_utils_local.dart';
import '../../../data/models/cycle_day_log.dart';
import '../../../data/models/cycle_prediction.dart';
import '../../../data/models/flow_level.dart';
import '../../../widgets/flow_safe_app_bar.dart';
import '../../../widgets/flow_safe_day_sheet.dart';
import '../../../widgets/flow_safe_empty_state.dart';
import '../../../widgets/flow_safe_illustration.dart';
import '../../../widgets/flow_safe_section_card.dart';
import '../../../widgets/flow_safe_skeleton.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  late DateTime _visibleMonth;
  DateTime? _selectedDate;

  @override
  void initState() {
    super.initState();
    final n = DateTime.now();
    _visibleMonth = DateTime(n.year, n.month);
    _syncSelectionForVisibleMonth();
  }

  void _syncSelectionForVisibleMonth() {
    final cur = DateUtilsLocal.dateOnly(DateTime.now());
    if (cur.year == _visibleMonth.year && cur.month == _visibleMonth.month) {
      _selectedDate = cur;
    } else {
      _selectedDate = null;
    }
  }

  void _shiftMonth(int delta) {
    Haptics.selection(context);
    setState(() {
      _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month + delta);
      _syncSelectionForVisibleMonth();
    });
  }

  Future<void> _jumpToMonth() async {
    final today = DateUtilsLocal.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(_visibleMonth.year, _visibleMonth.month, 1),
      firstDate: DateTime(today.year - 15),
      lastDate: DateTime(today.year + 1, 12, 31),
      initialDatePickerMode: DatePickerMode.year,
      helpText: 'Jump to a month',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _visibleMonth = DateTime(picked.year, picked.month);
      _syncSelectionForVisibleMonth();
    });
  }

  /// Future days can't be logged or edited. An imported entry dated in
  /// the future stays visible but locked (and is ignored by estimates).
  bool _refuseFuture(DateTime day) {
    if (!day.isAfter(DateUtilsLocal.dateOnly(DateTime.now()))) return false;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Future days can\'t be logged yet.')),
      );
    return true;
  }

  Future<void> _onDayTapped(int day) async {
    final tapped = DateTime(_visibleMonth.year, _visibleMonth.month, day);
    if (_refuseFuture(tapped)) return;
    setState(() => _selectedDate = tapped);
    Haptics.selection(context);
    await FlowSafeDaySheet.show(context, date: tapped);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final monthTitle = DateFormat('MMMM y').format(_visibleMonth);
    final firstWeekday =
        DateTime(_visibleMonth.year, _visibleMonth.month).weekday % 7;
    final daysInMonth = DateTime(
      _visibleMonth.year,
      _visibleMonth.month + 1,
      0,
    ).day;

    final monthLogsAsync = ref.watch(cycleLogsForMonthProvider(_visibleMonth));
    final markersByDay = monthLogsAsync.maybeWhen(
      data: (logs) => <int, CycleDayLog>{
        for (final log in logs)
          if (hasLoggedContent(log)) log.date.day: log,
      },
      orElse: () => const <int, CycleDayLog>{},
    );

    final symptomDays = ref
        .watch(allSymptomLogsProvider)
        .maybeWhen(
          data: (all) => <int>{
            for (final s in all)
              if (s.date.year == _visibleMonth.year &&
                  s.date.month == _visibleMonth.month)
                s.date.day,
          },
          orElse: () => const <int>{},
        );

    // Estimated window days in this month. Display only: nothing is saved.
    final outcome = ref.watch(predictionProvider).value;
    final forecastDays = <int>{};
    if (outcome is CyclePrediction &&
        outcome.timing != PredictionTiming.pastWindow) {
      for (
        var d = outcome.windowStart;
        !d.isAfter(outcome.windowEnd);
        d = DateTime(d.year, d.month, d.day + 1)
      ) {
        if (d.year == _visibleMonth.year && d.month == _visibleMonth.month) {
          forecastDays.add(d.day);
        }
      }
    }

    final recentAsync = ref.watch(recentCycleLogsProvider(5));

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          const FlowSafeSliverAppBar.large(
            title: 'Calendar',
            subtitle: 'Tap any day to log flow, pain, or a note',
          ),
          SliverPadding(
            // Narrow margins keep each of the seven day columns near 48dp.
            padding: const EdgeInsets.fromLTRB(
              Insets.lg,
              0,
              Insets.lg,
              Insets.xl,
            ),
            sliver: SliverList.list(
              children: [
                FlowSafeSectionCard(
                  tone: FlowSafeSectionTone.white,
                  padding: const EdgeInsets.fromLTRB(
                    Insets.xs,
                    Insets.lg,
                    Insets.xs,
                    Insets.lg,
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          IconButton(
                            tooltip: 'Previous month',
                            onPressed: () => _shiftMonth(-1),
                            icon: const Icon(Icons.chevron_left_rounded),
                          ),
                          Expanded(
                            child: Semantics(
                              button: true,
                              hint: 'Opens a month and year picker',
                              child: TextButton(
                                style: TextButton.styleFrom(
                                  minimumSize: const Size(48, 48),
                                  foregroundColor:
                                      theme.textTheme.titleLarge?.color,
                                ),
                                onPressed: _jumpToMonth,
                                child: Text(
                                  monthTitle,
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.titleLarge,
                                ),
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Next month',
                            onPressed: () => _shiftMonth(1),
                            icon: const Icon(Icons.chevron_right_rounded),
                          ),
                        ],
                      ),
                      const SizedBox(height: Insets.sm),
                      const _WeekdayRow(),
                      const SizedBox(height: Insets.md),
                      _MonthGrid(
                        firstWeekday: firstWeekday,
                        daysInMonth: daysInMonth,
                        visibleMonth: _visibleMonth,
                        selectedDate: _selectedDate,
                        markersByDay: markersByDay,
                        symptomDays: symptomDays,
                        forecastDays: forecastDays,
                        onDayTapped: _onDayTapped,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: Insets.lg),
                const _FlowLegend(),
                const SizedBox(height: Insets.md),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => context.push('/log-range'),
                    icon: const Icon(Icons.date_range_rounded),
                    label: const Text('Log several days at once'),
                  ),
                ),
                const SizedBox(height: Insets.md),
                Text('Recent Logs', style: theme.textTheme.titleLarge),
                const SizedBox(height: Insets.md),
                recentAsync.when(
                  loading: () => Column(
                    children: const [
                      FlowSafeSkeletonCard(height: 72),
                      SizedBox(height: Insets.sm),
                      FlowSafeSkeletonCard(height: 72),
                    ],
                  ),
                  error: (_, _) => FlowSafeEmptyState(
                    illustration: FlowSafeIllustration.empty,
                    headline: 'Could not load recent logs',
                    body:
                        'Your logs are stored on this phone. Try loading '
                        'them again.',
                    cta: FilledButton(
                      onPressed: () => ref.invalidate(recentCycleLogsProvider),
                      child: const Text('Try again'),
                    ),
                  ),
                  data: (logs) {
                    if (logs.isEmpty) {
                      return FlowSafeSectionCard(
                        tone: FlowSafeSectionTone.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: Insets.lg,
                          vertical: Insets.lg,
                        ),
                        child: const FlowSafeEmptyState(
                          compact: true,
                          illustration: FlowSafeIllustration.empty,
                          headline: 'No logs yet',
                          body:
                              'Tap a day in the grid above or use Today to start.',
                        ),
                      );
                    }
                    return Column(
                      children: [
                        for (final log in logs)
                          Padding(
                            padding: const EdgeInsets.only(bottom: Insets.sm),
                            child: LogRow(
                              date: log.date,
                              level: log.flowLevel,
                              hasNote: (log.note ?? '').isNotEmpty,
                              hasPain: log.painLevel != null,
                              onTap: () async {
                                if (_refuseFuture(log.date)) return;
                                setState(() {
                                  _visibleMonth = DateTime(
                                    log.date.year,
                                    log.date.month,
                                  );
                                  _selectedDate = log.date;
                                });
                                await FlowSafeDaySheet.show(
                                  context,
                                  date: log.date,
                                );
                              },
                            ),
                          ),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            style: TextButton.styleFrom(
                              minimumSize: const Size(48, 48),
                            ),
                            onPressed: () => context.push('/history'),
                            child: const Text('View all logs'),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WeekdayRow extends StatelessWidget {
  const _WeekdayRow();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: ['S', 'M', 'T', 'W', 'T', 'F', 'S']
          .map(
            (d) => Expanded(
              child: Text(
                d,
                textAlign: TextAlign.center,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          )
          .toList(),
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.firstWeekday,
    required this.daysInMonth,
    required this.visibleMonth,
    required this.selectedDate,
    required this.markersByDay,
    required this.symptomDays,
    required this.forecastDays,
    required this.onDayTapped,
  });

  final int firstWeekday;
  final int daysInMonth;
  final DateTime visibleMonth;
  final DateTime? selectedDate;
  final Map<int, CycleDayLog> markersByDay;

  /// Days of the visible month with at least one symptom.
  final Set<int> symptomDays;

  /// Days inside the estimated next-period window (an estimate, not a log).
  final Set<int> forecastDays;
  final ValueChanged<int> onDayTapped;

  bool _isToday(int day) {
    final now = DateTime.now();
    return now.year == visibleMonth.year &&
        now.month == visibleMonth.month &&
        now.day == day;
  }

  bool _isDaySelected(int day) {
    if (selectedDate == null) return false;
    return selectedDate!.year == visibleMonth.year &&
        selectedDate!.month == visibleMonth.month &&
        selectedDate!.day == day;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Bigger text gets a bigger circle (and row) so numbers never clip.
    final dayCircle = MediaQuery.textScalerOf(
      context,
    ).scale(36).clamp(36.0, 56.0);
    return GridView.builder(
      padding: EdgeInsets.zero,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: firstWeekday + daysInMonth,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        mainAxisExtent: dayCircle + 16,
      ),
      itemBuilder: (context, index) {
        if (index < firstWeekday) return const SizedBox.shrink();
        final day = index - firstWeekday + 1;
        final isSelected = _isDaySelected(day);
        final isToday = _isToday(day);
        final log = markersByDay[day];
        final level = log?.flowLevel;
        // Filled dot: flow or spotting. Hollow ring: logged "No flow".
        // Short bar: pain or a note without flow. Nothing: not logged.
        final markerColor = (level == null || level == FlowLevel.none)
            ? null
            : level.markerDot;
        final loggedNoFlow = level == FlowLevel.none;
        final hasSymptoms = symptomDays.contains(day);
        final loggedOther =
            (log != null && level == null) || (hasSymptoms && level == null);

        final inForecast = forecastDays.contains(day);
        final fmtted = DateFormat(
          'MMMM d',
        ).format(DateTime(visibleMonth.year, visibleMonth.month, day));

        return Semantics(
          button: true,
          selected: isSelected,
          label:
              '${calendarDayLabel(fmtted, log, hasSymptoms: hasSymptoms)}'
              '${inForecast ? ', inside the estimated period window' : ''}',
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => onDayTapped(day),
              customBorder: const CircleBorder(),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Hero(
                      tag:
                          'day-sheet-${DateTime(visibleMonth.year, visibleMonth.month, day).toIso8601String()}',
                      child: Material(
                        color: Colors.transparent,
                        child: AnimatedContainer(
                          duration: Motion.fast,
                          curve: Motion.gentle,
                          width: dayCircle,
                          height: dayCircle,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? theme.colorScheme.primary
                                : inForecast
                                ? theme.colorScheme.primary.withValues(
                                    alpha: 0.14,
                                  )
                                : null,
                            shape: BoxShape.circle,
                            border: !isSelected && isToday
                                ? Border.all(
                                    color: theme.colorScheme.primary.withValues(
                                      alpha: 0.55,
                                    ),
                                    width: 1.5,
                                  )
                                : !isSelected && inForecast
                                // An outline, so the estimate never relies on
                                // colour alone.
                                ? Border.all(
                                    color: theme.colorScheme.primary.withValues(
                                      alpha: 0.35,
                                    ),
                                  )
                                : null,
                          ),
                          child: Text(
                            '$day',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: isSelected
                                  ? theme.colorScheme.onPrimary
                                  : null,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    SizedBox(
                      height: 6,
                      child: markerColor != null
                          ? Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: markerColor,
                                shape: BoxShape.circle,
                              ),
                            )
                          : loggedNoFlow
                          ? Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: theme.colorScheme.onSurfaceVariant,
                                  width: 1,
                                ),
                              ),
                            )
                          : loggedOther
                          ? const _OtherLogMarker()
                          : null,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _FlowLegend extends StatelessWidget {
  const _FlowLegend();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final entries = <(FlowLevel, String)>[
      (FlowLevel.spotting, 'Spotting'),
      (FlowLevel.medium, 'Period'),
      (FlowLevel.heavy, 'Heavy'),
    ];
    return Wrap(
      spacing: Insets.md,
      runSpacing: Insets.sm,
      children: [
        for (final (level, label) in entries)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: level.markerDot,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: Insets.xs),
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: theme.colorScheme.primary.withValues(alpha: 0.14),
                border: Border.all(
                  color: theme.colorScheme.primary.withValues(alpha: 0.35),
                ),
              ),
            ),
            const SizedBox(width: Insets.xs),
            Text(
              'Estimated window',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: theme.colorScheme.onSurfaceVariant,
                  width: 1,
                ),
              ),
            ),
            const SizedBox(width: Insets.xs),
            Text(
              'No flow',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const _OtherLogMarker(),
            const SizedBox(width: Insets.xs),
            Text(
              'Pain or note',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: theme.colorScheme.primary.withValues(alpha: 0.55),
                  width: 1.5,
                ),
              ),
            ),
            const SizedBox(width: Insets.xs),
            Text(
              'Today',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class LogRow extends StatelessWidget {
  const LogRow({
    super.key,
    required this.date,
    required this.level,
    required this.hasNote,
    required this.hasPain,
    required this.onTap,
    this.hasSymptoms = false,
  });

  final DateTime date;

  /// Null when only pain or a note was recorded for the day.
  final FlowLevel? level;
  final bool hasNote;
  final bool hasPain;
  final bool hasSymptoms;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final level = this.level;
    final isDarkDrop =
        level == FlowLevel.heavy ||
        level == FlowLevel.veryHeavy ||
        level == FlowLevel.medium;
    final iconColor = level == null
        ? theme.colorScheme.onSurfaceVariant
        : isDarkDrop
        ? Colors.white
        : level.flowForeground;
    final tags = <String>[
      level?.label ?? 'Flow not recorded',
      if (hasPain) 'Pain',
      if (hasSymptoms) 'Symptoms',
      if (hasNote) 'Note',
    ];

    return Material(
      color: theme.cardTheme.color,
      borderRadius: BorderRadius.circular(Radii.xl),
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.xl),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Insets.md,
            vertical: Insets.md,
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color:
                      level?.flowBackground ??
                      theme.colorScheme.surfaceContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  level == null
                      ? Icons.water_drop_outlined
                      : Icons.water_drop_rounded,
                  color: iconColor,
                  size: 24,
                ),
              ),
              const SizedBox(width: Insets.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      DateFormat('EEE, MMM d').format(date),
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(tags.join(' · '), style: theme.textTheme.bodyMedium),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: FlowSafeColors.sage.withValues(alpha: 0.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Whether a saved day holds anything the person entered.
bool hasLoggedContent(CycleDayLog log) =>
    log.flowLevel != null ||
    log.painLevel != null ||
    (log.note?.trim().isNotEmpty ?? false);

/// What a screen reader says for a calendar day. It mentions that a note
/// exists but never reads it aloud, since others may be listening.
String calendarDayLabel(
  String date,
  CycleDayLog? log, {
  bool hasSymptoms = false,
}) {
  final hasLog = log != null && hasLoggedContent(log);
  if (!hasLog && !hasSymptoms) return '$date, not logged';
  final parts = [
    date,
    if (hasSymptoms) 'symptoms logged',
    if (hasLog && log.flowLevel != null) log.flowLevel!.label,
    if (hasLog && log.painLevel != null) 'pain ${log.painLevel} of 10',
    if (hasLog && (log.note?.trim().isNotEmpty ?? false)) 'has a note',
  ];
  return parts.join(', ');
}

/// Marks a day with pain or a note but no flow, so it never looks unlogged.
class _OtherLogMarker extends StatelessWidget {
  const _OtherLogMarker();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 2.5,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        borderRadius: BorderRadius.circular(Radii.pill),
      ),
    );
  }
}
