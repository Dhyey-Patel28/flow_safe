import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/flow_safe_colors.dart';
import '../../../app/flow_safe_tokens.dart';
import '../../../app/providers.dart';
import '../../../core/constants/privacy_constants.dart';
import '../../../data/models/cycle_prediction.dart';
import '../../../services/predictions/cycle_notes_service.dart';
import '../../../services/predictions/population_model.dart';
import '../../../services/predictions/track_record_service.dart';
import '../../../widgets/flow_safe_app_bar.dart';
import '../../../widgets/flow_safe_empty_state.dart';
import '../../../widgets/flow_safe_illustration.dart';
import '../../../widgets/flow_safe_expandable_card.dart';
import '../../../widgets/flow_safe_section_card.dart';
import '../../../widgets/flow_safe_skeleton.dart';
import 'widgets/cycle_sparkline.dart';

class InsightsScreen extends ConsumerWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final statsAsync = ref.watch(cycleStatsProvider);
    final logsAsync = ref.watch(pastCycleLogsProvider);
    final stats = ref.watch(cycleStatsServiceProvider);
    final prediction = ref.watch(predictionProvider).value;

    final cycleLengths = logsAsync.maybeWhen(
      data: stats.countedCycleLengths,
      orElse: () => const <int>[],
    );

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          const FlowSafeSliverAppBar.large(
            title: 'Insights',
            subtitle: 'Patterns from your private history',
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              Insets.xl,
              0,
              Insets.xl,
              Insets.xl,
            ),
            sliver: SliverList.list(
              children: [
                statsAsync.when(
                  loading: () => Column(
                    children: const [
                      FlowSafeSkeletonCard(height: 88),
                      SizedBox(height: Insets.md),
                      FlowSafeSkeletonCard(height: 160),
                      SizedBox(height: Insets.md),
                      FlowSafeSkeletonCard(height: 140),
                    ],
                  ),
                  error: (_, _) => FlowSafeSectionCard(
                    tone: FlowSafeSectionTone.white,
                    icon: Icons.error_outline_rounded,
                    title: 'Could not load insights',
                    child: Text(
                      'Try restarting the app.',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                  data: (stats) {
                    if (stats.totalPeriods == 0) {
                      return const FlowSafeEmptyState(
                        illustration: FlowSafeIllustration.empty,
                        headline: 'A few logs unlocks insights',
                        body:
                            'Tap a flow level on Today, or pick a day on the Calendar. '
                            'After your first period you\'ll get a rough '
                            'estimate, and after a few cycles you\'ll see your '
                            'own patterns here.',
                      );
                    }
                    return _Insights(
                      stats: stats,
                      cycleLengths: cycleLengths,
                      prediction: prediction,
                    );
                  },
                ),
                const _GapsCard(),
                const _PatternsCard(),
                const _TrackRecordCard(),
                const _CycleNotesCard(),
                const SizedBox(height: Insets.md),
                const _ModelInfoCard(),
                const SizedBox(height: Insets.md),
                const _LessReliableCard(),
                const SizedBox(height: Insets.lg),
                const _MedicalDisclaimer(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Insights extends StatelessWidget {
  const _Insights({
    required this.stats,
    required this.cycleLengths,
    required this.prediction,
  });

  final CycleStatsSnapshot stats;
  final List<int> cycleLengths;
  final PredictionOutcome? prediction;

  static String _days(double? v) => v == null ? '—' : '${v.round()}d';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final typicalCycle = stats.typicalCycleLength;
    final p = prediction;
    final confidence = p is CyclePrediction ? p.confidence : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _MiniStat(
                label: stats.completedCycles == 1
                    ? 'Your cycle'
                    : 'Typical cycle',
                value: _days(typicalCycle),
                icon: Icons.autorenew_rounded,
                tone: FlowSafeSectionTone.mint,
              ),
            ),
            const SizedBox(width: Insets.md),
            Expanded(
              child: _MiniStat(
                label: 'Typical period',
                value: _days(stats.typicalPeriodLength),
                icon: Icons.water_drop_rounded,
                tone: FlowSafeSectionTone.blue,
              ),
            ),
            const SizedBox(width: Insets.md),
            Expanded(
              child: _MiniStat(
                label: 'Periods',
                value: '${stats.totalPeriods}',
                icon: Icons.event_note_rounded,
                tone: FlowSafeSectionTone.lavender,
              ),
            ),
          ],
        ),
        const SizedBox(height: Insets.md),
        FlowSafeSectionCard(
          tone: FlowSafeSectionTone.mint,
          icon: Icons.show_chart_rounded,
          title: 'Cycle History',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (typicalCycle != null) ...[
                RichText(
                  text: TextSpan(
                    style: theme.textTheme.bodyLarge,
                    children: [
                      TextSpan(
                        text: switch (stats.completedCycles) {
                          1 => 'Your one cycle so far lasted ',
                          2 => 'Your two cycles so far lasted ',
                          _ => 'Your cycles usually last about ',
                        },
                      ),
                      TextSpan(
                        text: stats.completedCycles == 2
                            ? '${stats.shortestCycle} and '
                                  '${stats.longestCycle} days'
                            : '${typicalCycle.round()} days',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const TextSpan(text: '.'),
                    ],
                  ),
                ),
                if (stats.completedCycles > 2 &&
                    stats.shortestCycle != stats.longestCycle)
                  Padding(
                    padding: const EdgeInsets.only(top: Insets.xs),
                    child: Text(
                      'Recently they have ranged from ${stats.shortestCycle} '
                      'to ${stats.longestCycle} days.',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
              ] else
                Text(
                  'Log one more period to see how long your cycles last.',
                  style: theme.textTheme.bodyLarge,
                ),
              const SizedBox(height: Insets.md),
              CycleSparkline(lengths: cycleLengths),
            ],
          ),
        ),
        const SizedBox(height: Insets.md),
        FlowSafeSectionCard(
          tone: FlowSafeSectionTone.blue,
          icon: Icons.water_drop_outlined,
          title: 'Period Duration',
          child: Row(
            children: [
              PeriodDurationRing(average: stats.typicalPeriodLength),
              const SizedBox(width: Insets.lg),
              Expanded(
                child: Text(
                  stats.typicalPeriodLength == null
                      ? 'Shown once FlowSafe can estimate how long your '
                            'periods last. Log each bleeding day, or "No '
                            'flow" on the first day it stops.'
                      : 'First to last bleeding day you logged. Many periods '
                            'last 3–7 days (the shaded arc).',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: Insets.md),
        FlowSafeExpandableCard(
          icon: Icons.bar_chart_rounded,
          title: 'How rough the estimate is',
          titleTrailing: confidence == null
              ? null
              : _ConfidencePill(confidence: confidence),
          summary: Text(switch (p) {
            CyclePrediction(:final cyclesUsed, :final halfWidthDays) =>
              'Based on $cyclesUsed cycle${cyclesUsed == 1 ? '' : 's'}, '
                  'reaching up to $halfWidthDays days either side.',
            PopulationEstimate(:final halfWidthDays) =>
              'A rough estimate (±$halfWidthDays days) from FlowSafe\'s '
                  'built-in model of typical cycles.',
            _ => 'No estimate yet. Log a period to get a first rough estimate.',
          }, style: theme.textTheme.bodyMedium),
          details: Text(switch (p) {
            CyclePrediction(:final cyclesUsed) =>
              '${cyclesUsed < 3 ? 'With fewer than three cycles its centre sits between your middle cycle length and the typical length from published research, weighted towards yours, and it is widened so it reaches your middle length. ' : 'Its width comes from how far most of your recent cycles were from your typical length. '}'
                  'One very different cycle (for example after a missed log) '
                  'may not widen it, but it keeps the label from reaching '
                  '"Steadier". The label is a rough guide, not a measured '
                  'accuracy.',
            PopulationEstimate() =>
              'There is only one period start FlowSafe can count so far '
                  '(bleeding less than 10 days after it isn\'t counted as a '
                  'new period). From your next period on, your own cycles '
                  'count more with each one.',
            _ => 'Tap a flow level on Today to log a period.',
          }, style: theme.textTheme.bodyMedium),
        ),
      ],
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.label,
    required this.value,
    required this.icon,
    required this.tone,
  });

  final String label;
  final String value;
  final IconData icon;
  final FlowSafeSectionTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FlowSafeSectionCard(
      tone: tone,
      padding: const EdgeInsets.symmetric(
        horizontal: Insets.md,
        vertical: Insets.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.onSurface),
          const SizedBox(height: Insets.sm),
          Text(
            value,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
              fontSize: 22,
            ),
          ),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfidencePill extends StatelessWidget {
  const _ConfidencePill({required this.confidence});

  final PredictionConfidence confidence;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Insets.md, vertical: 4),
      decoration: BoxDecoration(
        color: FlowSafeColors.navPill,
        borderRadius: BorderRadius.circular(Radii.pill),
      ),
      child: Text(
        confidence.label,
        style: theme.textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.w700,
          color: FlowSafeColors.sage,
        ),
      ),
    );
  }
}

class _MedicalDisclaimer extends StatelessWidget {
  const _MedicalDisclaimer();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(Insets.lg),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(Radii.lg),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: 22,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(width: Insets.md),
          Expanded(
            child: Text(
              PrivacyConstants.medicalDisclaimer,
              style: theme.textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}

/// How FlowSafe's estimates have done on this person's own past cycles.
/// Hidden until there are enough periods to compare.
class _TrackRecordCard extends ConsumerWidget {
  const _TrackRecordCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final record = ref.watch(trackRecordProvider).value;
    if (record == null ||
        record.evaluated < TrackRecordService.minEvaluatedToShow) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final error = record.meanAbsoluteErrorDays!;
    final rounded = error.round();
    final errorText = error < 1
        ? 'less than a day'
        : '$rounded ${rounded == 1 ? 'day' : 'days'}';
    return Padding(
      padding: const EdgeInsets.only(bottom: Insets.md),
      child: FlowSafeExpandableCard(
        icon: Icons.fact_check_outlined,
        title: 'How estimates fit your past logs',
        summary: Text(
          'Replaying your current logs, ${record.hits} of the last '
          '${record.evaluated} logged starts fell inside the estimated '
          'window.',
          style: theme.textTheme.bodyMedium,
        ),
        details: Text(
          'FlowSafe replayed its estimates for your last ${record.evaluated} '
          'counted cycles using the dates you have logged. The middle of '
          'those windows was about $errorText from the logged start, on '
          'average.\n\n'
          'This is a look back using your current records, so adding or '
          'editing past logs can change it. Wider windows are easier to fall '
          'inside, and past results can\'t promise how the next estimate '
          'will do.',
          style: theme.textTheme.bodyMedium,
        ),
      ),
    );
  }
}

/// Gentle notes comparing recent cycles with published typical ranges.
/// Shows nothing until there are enough cycles to see a pattern.
class _CycleNotesCard extends ConsumerWidget {
  const _CycleNotesCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notes = ref.watch(cycleNotesProvider).value ?? const <CycleNote>[];
    if (notes.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: Insets.md),
      child: FlowSafeSectionCard(
        tone: FlowSafeSectionTone.lavender,
        icon: Icons.lightbulb_outline_rounded,
        title: 'Notes about your cycle',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (i, note) in notes.indexed) ...[
              if (i > 0) const SizedBox(height: Insets.md),
              Semantics(
                container: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      note.title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: Insets.xs),
                    Text(note.body, style: theme.textTheme.bodyMedium),
                  ],
                ),
              ),
            ],
            const SizedBox(height: Insets.md),
            Text(
              'Compared with ranges in the FIGO 2018 menstrual guidelines, '
              'using cycles from the past year. FlowSafe only knows the days '
              'you logged. These notes are not a diagnosis.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Gentle notes on when an estimate deserves less trust. FlowSafe never
/// asks about age, diagnoses or contraception, so it can't tell when its
/// estimates fit poorly; this card is always available.
class _LessReliableCard extends StatelessWidget {
  const _LessReliableCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FlowSafeExpandableCard(
      icon: Icons.help_outline_rounded,
      title: 'When estimates may be less reliable',
      summary: Text(
        'Periods can be harder to predict in the first years after they '
        'begin, after pregnancy, around perimenopause and with hormonal '
        'contraception. Do not use these estimates as contraception.',
        style: theme.textTheme.bodyMedium,
      ),
      details: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Breastfeeding and conditions such as polycystic ovary syndrome '
            '(PCOS) can also affect timing. FlowSafe can\'t predict when '
            'periods will return after pregnancy.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: Insets.sm),
          Text(
            'FlowSafe only knows what you log, so it cannot tell why your '
            'pattern has changed. A missed log can make a cycle look longer '
            'and affect later estimates.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: Insets.sm),
          Text(
            'These estimates cannot tell you when you ovulate or whether you '
            'could become pregnant.',
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Explains the built-in model in plain words, including what it does not
/// do with personal data.
class _ModelInfoCard extends StatelessWidget {
  const _ModelInfoCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const model = PopulationCycleModel.v1;
    return FlowSafeExpandableCard(
      tone: FlowSafeSectionTone.privacy,
      icon: Icons.memory_rounded,
      title: 'How estimates work',
      summary: Text(
        'A small built-in model of typical cycles. It runs only on this '
        'phone, uses your logs, and collects no extra details about you.',
        style: theme.textTheme.bodyMedium,
      ),
      details: Text(
        'It is based on figures from published studies and starts from an '
        'average of about ${model.meanCycleDays.round()} days, giving your '
        'own cycles more weight with each one you log. Its accuracy hasn\'t '
        'been measured, so treat every window as a rough guide. It never '
        'connects to the internet.',
        style: theme.textTheme.bodyMedium,
      ),
    );
  }
}

/// Repeating patterns in the person's own logs, each with the count behind it.
class _PatternsCard extends ConsumerWidget {
  const _PatternsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final patterns = ref.watch(personalPatternsProvider).value;
    if (patterns == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: Insets.md),
      child: FlowSafeExpandableCard(
        icon: Icons.insights_rounded,
        title: 'Patterns in your logs',
        summary: Text(
          patterns.isEmpty
              ? 'Nothing repeats clearly yet. After a few more logged periods, '
                    'FlowSafe can point out things like the days your flow is '
                    'usually heaviest. It only counts what you actually logged.'
              : patterns.first.headline,
          style: theme.textTheme.bodyMedium,
        ),
        details: patterns.isEmpty
            ? const SizedBox.shrink()
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final p in patterns) ...[
                    Text(p.headline, style: theme.textTheme.titleSmall),
                    const SizedBox(height: 2),
                    Text(p.evidence, style: theme.textTheme.bodyMedium),
                    const SizedBox(height: Insets.md),
                  ],
                  Text(
                    'These are repeats in your own history, not predictions or '
                    'medical advice. Days you did not log are never counted.',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
      ),
    );
  }
}

/// Long gaps between logged periods, with what FlowSafe did about them.
class _GapsCard extends ConsumerWidget {
  const _GapsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final gaps = ref.watch(historyGapsProvider).value;
    if (gaps == null || gaps.isEmpty) return const SizedBox.shrink();
    final fmt = DateFormat('d MMM y');
    return Padding(
      padding: const EdgeInsets.only(bottom: Insets.md),
      child: FlowSafeSectionCard(
        tone: FlowSafeSectionTone.lavender,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Long gaps in your history',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: Insets.sm),
            for (final g in gaps.take(3)) ...[
              Text(
                '${g.days} days between the starts on ${fmt.format(g.from)} '
                'and ${fmt.format(g.to)}. Did a period go unlogged?',
                style: theme.textTheme.bodyMedium,
              ),
              if (g.excludedFromEstimates)
                Text(
                  'This one is left out of your estimates.',
                  style: theme.textTheme.bodySmall,
                ),
              const SizedBox(height: Insets.sm),
            ],
            Text(
              'If a period is missing, add it from the Calendar. If this gap '
              'is right, no log needs correcting. Cycles that are often very '
              'long, or periods that stop, are worth mentioning to a '
              'clinician.',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
