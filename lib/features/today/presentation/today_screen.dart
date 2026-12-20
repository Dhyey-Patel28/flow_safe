import '../../../services/haptics/haptics_service.dart';
import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../../app/flow_safe_colors.dart';
import '../../../app/flow_safe_tokens.dart';
import '../../../app/providers.dart';
import '../../../data/models/cycle_day_log.dart';
import '../../../data/models/cycle_prediction.dart';
import '../../../data/models/flow_level.dart';
import '../../../services/predictions/population_model.dart';
import '../../../services/predictions/personal_patterns_service.dart';
import '../../../services/predictions/prediction_service.dart';
import '../../../widgets/flow_safe_app_bar.dart';
import '../../../widgets/flow_safe_day_sheet.dart';
import '../../../widgets/flow_safe_entrance.dart';
import '../../../widgets/flow_safe_section_card.dart';
import '../../../widgets/lumi.dart';

class TodayScreen extends ConsumerStatefulWidget {
  const TodayScreen({super.key});

  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen> {
  static const _uuid = Uuid();

  /// Bumped after a log is saved, so Lumi celebrates.
  int _pulse = 0;

  /// Lumi hops once per app run, shortly after Today opens, so people notice
  /// it can be played with. Skipped under tests and reduced motion.
  static bool _nudged = false;
  Timer? _nudge;

  @override
  void initState() {
    super.initState();
    if (_nudged || Platform.environment['FLUTTER_TEST'] == 'true') return;
    _nudge = Timer(const Duration(milliseconds: 2200), () {
      if (!mounted || MediaQuery.disableAnimationsOf(context)) return;
      _nudged = true;
      setState(() => _pulse++);
    });
  }

  @override
  void dispose() {
    _nudge?.cancel();
    super.dispose();
  }

  Future<void> _onLevelTapped(
    FlowLevel level,
    DateTime today,
    AsyncValue<CycleDayLog?> loaded,
  ) async {
    // Until today's log has loaded, saving could wipe its note and pain.
    if (!loaded.hasValue || loaded.isLoading) return;
    final existing = loaded.value;
    Haptics.confirm(context);
    final repo = ref.read(cycleLogRepositoryProvider);
    final now = DateTime.now();

    await repo.upsert(
      CycleDayLog(
        id: existing?.id ?? _uuid.v4(),
        date: today,
        flowLevel: level,
        painLevel: existing?.painLevel,
        note: existing?.note,
        createdAt: existing?.createdAt ?? now,
        updatedAt: now,
      ),
    );
    if (!mounted) return;
    setState(() => _pulse++);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('${level.label} logged for today')));
  }

  /// Lumi's mood follows the day: happy once something is logged, sleepy
  /// late at night, calm otherwise.
  LumiMood _moodFor(bool logged) {
    if (logged) return LumiMood.happy;
    final h = DateTime.now().hour;
    return (h >= 22 || h < 5) ? LumiMood.sleepy : LumiMood.calm;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // One date for showing and saving, which moves on at midnight.
    final today = ref.watch(todayProvider);
    final titleDate = DateFormat('EEEE, MMMM d').format(today);

    final logAsync = ref.watch(cycleLogForDateProvider(today));
    final selectedLevel = logAsync.value?.flowLevel;
    final predictionAsync = ref.watch(predictionProvider);
    final cycleDayAsync = ref.watch(currentCycleDayProvider);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          FlowSafeSliverAppBar.large(title: 'Today', subtitle: titleDate),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              Insets.xl,
              0,
              Insets.xl,
              Insets.xl,
            ),
            sliver: SliverList.list(
              children: [
                _CycleDayHero(
                  cycleDay: cycleDayAsync.value,
                  mood: _moodFor(selectedLevel != null),
                  pulse: _pulse,
                ),
                const SizedBox(height: Insets.xl),
                FlowSafeEntrance(
                  index: 1,
                  child: Text(
                    'How is your flow today?',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                const SizedBox(height: Insets.md),
                FlowSafeEntrance(
                  index: 2,
                  child: _FlowGrid(
                    selected: selectedLevel,
                    onTap: (level) => _onLevelTapped(level, today, logAsync),
                  ),
                ),
                const SizedBox(height: Insets.lg),
                FlowSafeEntrance(
                  index: 3,
                  child: _AddDetailRow(
                    hasNote: (logAsync.value?.note ?? '').isNotEmpty,
                    hasPain: logAsync.value?.painLevel != null,
                    onTap: () => FlowSafeDaySheet.show(context, date: today),
                  ),
                ),
                const SizedBox(height: Insets.xl),
                FlowSafeEntrance(
                  index: 4,
                  child: _PredictionStrip(prediction: predictionAsync),
                ),
                if (ref.watch(todayRecommendationProvider) case final tip?) ...[
                  const SizedBox(height: Insets.md),
                  _TipCard(tip: tip),
                ],
                const SizedBox(height: Insets.lg),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CycleDayHero extends StatelessWidget {
  const _CycleDayHero({
    required this.cycleDay,
    required this.mood,
    required this.pulse,
  });

  final int? cycleDay;
  final LumiMood mood;
  final int pulse;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final hasDay = cycleDay != null;

    // At large text sizes the heading already carries the day number.
    // Give it the badge's space so Lumi stays available alongside it.
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    return Container(
      padding: const EdgeInsets.fromLTRB(
        Insets.xl,
        Insets.lg,
        Insets.lg,
        Insets.md,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [
                  theme.colorScheme.surfaceContainerHigh,
                  theme.colorScheme.surfaceContainer,
                ]
              : [
                  FlowSafeColors.predictionCard,
                  FlowSafeColors.predictionIconBg.withValues(alpha: 0.6),
                ],
        ),
        borderRadius: BorderRadius.circular(Radii.xl),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: FlowSafeColors.sage.withValues(alpha: 0.06),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (!largeText) ...[
            ExcludeSemantics(
              child: Container(
                width: 64,
                height: 64,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  shape: BoxShape.circle,
                ),
                child: AnimatedSwitcher(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : Motion.base,
                  child: FittedBox(
                    key: ValueKey(cycleDay),
                    fit: BoxFit.scaleDown,
                    child: Text(
                      hasDay ? '$cycleDay' : '—',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: theme.colorScheme.onPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: Insets.lg),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  hasDay ? 'Cycle day $cycleDay' : 'Cycle day —',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  hasDay
                      ? 'Since your last period began.'
                      : 'Log a period start to begin.',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          if (largeText) const SizedBox(width: Insets.sm),
          Lumi(
            mood: mood,
            size: largeText ? 72 : 92,
            pulse: pulse,
            playful: true,
          ),
        ],
      ),
    );
  }
}

class _FlowGrid extends StatelessWidget {
  const _FlowGrid({required this.selected, required this.onTap});

  final FlowLevel? selected;
  final ValueChanged<FlowLevel> onTap;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    // Square tiles at normal text; taller when larger text needs the room
    // ("Very heavy" wraps to two lines).
    final large = scaler.scale(1) > 1.3;
    final columns = large ? 2 : 3;
    final lines = large ? 2 : 1;
    final contentHeight = 26 + Insets.xs + lines * scaler.scale(20) + 44;
    return FlowSafeSectionCard(
      tone: FlowSafeSectionTone.white,
      padding: const EdgeInsets.all(Insets.lg),
      child: LayoutBuilder(
        builder: (context, box) {
          final tileWidth =
              (box.maxWidth - (columns - 1) * Insets.sm) / columns;
          return GridView.count(
            padding: EdgeInsets.zero,
            crossAxisCount: columns,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: Insets.sm,
            crossAxisSpacing: Insets.sm,
            childAspectRatio: tileWidth / math.max(tileWidth, contentHeight),
            children: [
              for (final level in FlowLevel.values)
                _FlowTile(
                  level: level,
                  isSelected: selected == level,
                  onTap: () => onTap(level),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _FlowTile extends StatelessWidget {
  const _FlowTile({
    required this.level,
    required this.isSelected,
    required this.onTap,
  });

  final FlowLevel level;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final disable = MediaQuery.disableAnimationsOf(context);
    // Choosing a tile makes it pop and settle; deselecting eases back.
    final scale = isSelected && !disable ? 1.045 : 1.0;

    return AnimatedScale(
      scale: scale,
      duration: disable ? Duration.zero : const Duration(milliseconds: 420),
      curve: isSelected ? Curves.elasticOut : Motion.gentle,
      child: Semantics(
        button: true,
        selected: isSelected,
        label: 'Log ${level.label} flow for today',
        child: Material(
          color: level.flowBackground,
          borderRadius: BorderRadius.circular(Radii.lg),
          child: InkWell(
            borderRadius: BorderRadius.circular(Radii.lg),
            onTap: onTap,
            child: AnimatedContainer(
              duration: disable ? Duration.zero : Motion.fast,
              curve: Motion.gentle,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Radii.lg),
                border: isSelected
                    ? Border.all(color: theme.colorScheme.primary, width: 2.5)
                    : null,
              ),
              child: Stack(
                children: [
                  Align(
                    alignment: Alignment.topRight,
                    child: Padding(
                      padding: const EdgeInsets.all(Insets.sm),
                      child: AnimatedSwitcher(
                        duration: disable ? Duration.zero : Motion.base,
                        transitionBuilder: (child, animation) =>
                            ScaleTransition(
                              scale: animation,
                              child: FadeTransition(
                                opacity: animation,
                                child: child,
                              ),
                            ),
                        child: isSelected
                            ? Icon(
                                Icons.check_circle_rounded,
                                key: const ValueKey('check'),
                                size: 18,
                                color: level.flowForeground,
                              )
                            : const SizedBox(
                                key: ValueKey('empty'),
                                width: 18,
                                height: 18,
                              ),
                      ),
                    ),
                  ),
                  Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedScale(
                          scale: isSelected && !disable ? 1.25 : 1.0,
                          duration: disable
                              ? Duration.zero
                              : const Duration(milliseconds: 500),
                          curve: isSelected ? Curves.elasticOut : Motion.gentle,
                          child: Icon(
                            Icons.water_drop_rounded,
                            color: level.flowForeground,
                            size: 26,
                          ),
                        ),
                        const SizedBox(height: Insets.xs),
                        Text(
                          level.label,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: level.flowForeground,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AddDetailRow extends StatelessWidget {
  const _AddDetailRow({
    required this.hasNote,
    required this.hasPain,
    required this.onTap,
  });

  final bool hasNote;
  final bool hasPain;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tags = <String>[if (hasPain) 'Pain', if (hasNote) 'Note'];
    final summary = tags.isEmpty
        ? 'Add pain or a note for today'
        : 'Logged: ${tags.join(' · ')}';

    return Material(
      color: FlowSafeColors.lavenderChip,
      borderRadius: BorderRadius.circular(Radii.lg),
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.lg),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Insets.lg,
            vertical: Insets.md,
          ),
          child: Row(
            children: [
              Icon(
                Icons.edit_note_rounded,
                size: 22,
                color: FlowSafeColors.lavenderInk,
              ),
              const SizedBox(width: Insets.md),
              Expanded(
                child: Text(
                  summary,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: FlowSafeColors.lavenderInk,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: FlowSafeColors.lavenderInk.withValues(alpha: 0.6),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PredictionStrip extends StatefulWidget {
  const _PredictionStrip({required this.prediction});

  final AsyncValue<PredictionOutcome> prediction;

  @override
  State<_PredictionStrip> createState() => _PredictionStripState();
}

class _PredictionStripState extends State<_PredictionStrip> {
  bool _expanded = false;

  static String _windowText(DateTime start, DateTime end) {
    final fmt = DateFormat('MMM d');
    if (start.month == end.month && start.year == end.year) {
      return '${fmt.format(start)}–${end.day}';
    }
    return '${fmt.format(start)} – ${fmt.format(end)}';
  }

  static String _cycles(int n) => '$n cycle${n == 1 ? '' : 's'}';

  @override
  Widget build(BuildContext context) {
    final outcome = widget.prediction.value;
    final expandable =
        outcome is CyclePrediction || outcome is PopulationEstimate;
    return FlowSafeSectionCard(
      tone: FlowSafeSectionTone.prediction,
      onTap: expandable ? () => setState(() => _expanded = !_expanded) : null,
      child: AnimatedSwitcher(
        duration: Motion.base,
        switchInCurve: Motion.gentle,
        child: widget.prediction.when(
          loading: () => const _PredictionBody(
            key: ValueKey('loading'),
            title: 'Looking at your history…',
          ),
          error: (_, _) => const _PredictionBody(
            key: ValueKey('error'),
            title: 'Estimate unavailable',
            body:
                'FlowSafe couldn\'t load the estimate. Try reopening the app.',
          ),
          data: (outcome) => switch (outcome) {
            NoPeriodsLogged() => const _PredictionBody(
              key: ValueKey('none'),
              title: 'No estimate yet',
              body:
                  'Log your period when it starts, and FlowSafe will give a '
                  'first rough estimate.',
            ),
            PopulationEstimate() => _populationEstimate(outcome),
            CyclePrediction() => _estimate(context, outcome),
          },
        ),
      ),
    );
  }

  static String _notCounted(bool notCounted) => notCounted
      ? 'Bleeding logged less than 10 days after that start isn\'t counted '
            'as a new period, because FlowSafe can\'t tell it apart from a '
            'gap in logging, so this estimate is very rough. '
      : '';

  Widget _populationEstimate(PopulationEstimate p) {
    final window = _windowText(p.windowStart, p.windowEnd);
    final title = switch (p.timing) {
      PredictionTiming.upcoming => 'Next period roughly $window',
      PredictionTiming.withinWindow => 'Your period could start soon',
      PredictionTiming.pastWindow => 'No new period logged yet',
    };
    final lead = switch (p.timing) {
      PredictionTiming.upcoming => null,
      PredictionTiming.withinWindow => 'Rough window: $window.',
      PredictionTiming.pastWindow =>
        'The rough window ($window) has passed. It was based on typical '
            'cycles, not yours, so it may simply not fit you.',
    };
    final detail =
        'This first estimate isn\'t based on your cycles yet. It uses '
        'FlowSafe\'s built-in model of typical cycles from published '
        'research (about ${p.typicalCycleDays.round()} days on average), '
        'counted from your last period on '
        '${DateFormat('MMMM d').format(p.lastPeriodStart)}. The window is '
        'wide because cycles differ a lot between people. From your next '
        'period on, your own cycles count for more with each one, and after '
        'three cycles estimates use only your own pattern. '
        '${_notCounted(p.recentStartNotCounted)}'
        'Calculated on this device only.';
    return _PredictionBody(
      key: ValueKey('population-$_expanded-${p.timing}'),
      title: title,
      subtitle: 'Rough estimate · based on typical cycles, not yours yet',
      body: lead,
      detail: _expanded ? detail : null,
      expanded: _expanded,
      expandable: true,
    );
  }

  Widget _estimate(BuildContext context, CyclePrediction p) {
    final window = _windowText(p.windowStart, p.windowEnd);
    final title = switch (p.timing) {
      PredictionTiming.upcoming => 'Next period estimated $window',
      PredictionTiming.withinWindow => 'Your period could start any day',
      PredictionTiming.pastWindow => 'No new period logged yet',
    };
    final wide = p.halfWidthDays < 10
        ? null
        : p.cyclesUsed < 3
        ? 'With so few cycles logged, this window is very wide.'
        : 'Your cycles have varied a lot, so this window is very wide.';
    final lead = switch (p.timing) {
      PredictionTiming.upcoming => wide,
      PredictionTiming.withinWindow =>
        'Estimated window: $window.${wide == null ? '' : ' $wide'}',
      PredictionTiming.pastWindow =>
        'The estimated window ($window) has passed. FlowSafe can\'t tell '
            'why your period hasn\'t been logged. If it has started, you can '
            'log it on Today or the Calendar.',
    };
    final typical = p.typicalCycleDays.round();
    final reason =
        p.halfWidthDays == PredictionService.minHalfWidthFor(p.cyclesUsed)
        ? 'there are only ${_cycles(p.cyclesUsed)} to learn from so far'
        : p.leansOnPopulationModel
        ? 'it is widened so it reaches ${p.cyclesUsed == 1 ? 'your one cycle' : 'your middle value'} of $typical days'
        : 'most of your recent cycles were within ${p.halfWidthDays} days '
              'of your typical length';
    final centre = p.leansOnPopulationModel
        ? 'With so few cycles, the window is centred about '
              '${p.centreCycleDays} days after your last period: between '
              '${p.cyclesUsed == 1 ? 'your one cycle' : 'your middle value'} '
              'and the typical length from published '
              'research (about ${PopulationCycleModel.v1.meanCycleDays.round()} '
              'days), weighted towards yours. '
        : '';
    final detail =
        '${switch (p.cyclesUsed) {
          1 => 'Your one logged cycle was $typical days. ',
          2 => 'The middle of your two cycle lengths is $typical days (neither cycle need have been that long). ',
          _ => 'Your typical cycle is about $typical days (the middle value of your last ${_cycles(p.cyclesUsed)}). ',
        }}'
        '$centre'
        'The window reaches up to ${p.halfWidthDays} days either side because '
        '$reason. '
        '${p.cyclesOutsideWindow > 0 ? '${p.cyclesOutsideWindow} of those cycles fell outside this range, which can happen after a missed log. ' : ''}'
        '${_notCounted(p.recentStartNotCounted)}'
        'The label is a rough guide based on how many cycles there are and '
        'how much they vary, not a measured accuracy. '
        'Calculated on this device only.';

    return _PredictionBody(
      key: ValueKey('estimate-$_expanded-${p.timing}'),
      title: title,
      subtitle:
          '${p.confidence.label} estimate · based on ${_cycles(p.cyclesUsed)}',
      body: lead,
      detail: _expanded ? detail : null,
      expanded: _expanded,
      expandable: true,
    );
  }
}

class _PredictionBody extends StatelessWidget {
  const _PredictionBody({
    super.key,
    required this.title,
    this.subtitle,
    this.body,
    this.detail,
    this.expandable = false,
    this.expanded = false,
  });

  final String title;
  final String? subtitle;
  final String? body;
  final String? detail;
  final bool expandable;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(Insets.sm),
              decoration: const BoxDecoration(
                color: FlowSafeColors.predictionIconBg,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.water_drop_outlined,
                color: FlowSafeColors.sage,
                size: 22,
              ),
            ),
            const SizedBox(width: Insets.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: FlowSafeColors.textOnPrediction,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (subtitle != null)
                    Text(subtitle!, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            if (expandable)
              Semantics(
                label: expanded ? 'Hide details' : 'Show details',
                child: AnimatedRotation(
                  duration: Motion.fast,
                  turns: expanded ? 0.5 : 0,
                  child: Icon(
                    Icons.expand_more_rounded,
                    color: FlowSafeColors.sage,
                  ),
                ),
              ),
          ],
        ),
        if (body != null)
          Padding(
            padding: const EdgeInsets.only(top: Insets.md),
            child: Text(body!, style: theme.textTheme.bodyMedium),
          ),
        AnimatedSize(
          duration: Motion.base,
          curve: Motion.gentle,
          child: detail == null
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.only(top: Insets.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(detail!, style: theme.textTheme.bodyMedium),
                      TextButton(
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(48, 48),
                          alignment: Alignment.centerLeft,
                        ),
                        onPressed: () => context.go('/insights'),
                        child: const Text(
                          'When estimates may be less reliable',
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }
}

/// A gentle suggestion from this person's own history, with its evidence one
/// tap away. Never medical advice.
class _TipCard extends StatelessWidget {
  const _TipCard({required this.tip});

  final Recommendation tip;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FlowSafeSectionCard(
      tone: FlowSafeSectionTone.lavender,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.lightbulb_outline_rounded),
          const SizedBox(width: Insets.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tip.text, style: theme.textTheme.bodyMedium),
                const SizedBox(height: Insets.xs),
                Text(tip.because, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
