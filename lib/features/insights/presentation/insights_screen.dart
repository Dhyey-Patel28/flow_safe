import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/flow_safe_colors.dart';
import '../../../app/flow_safe_tokens.dart';
import '../../../app/providers.dart';
import '../../../core/constants/privacy_constants.dart';
import '../../../data/models/cycle_prediction.dart';
import '../../../widgets/flow_safe_app_bar.dart';
import '../../../widgets/flow_safe_empty_state.dart';
import '../../../widgets/flow_safe_illustration.dart';
import '../../../widgets/flow_safe_section_card.dart';
import '../../../widgets/flow_safe_skeleton.dart';
import 'widgets/cycle_sparkline.dart';

class InsightsScreen extends ConsumerWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final statsAsync = ref.watch(cycleStatsProvider);
    final logsAsync = ref.watch(allCycleLogsProvider);
    final stats = ref.watch(cycleStatsServiceProvider);

    final cycleLengths = logsAsync.maybeWhen(
      data: stats.cycleLengths,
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
                            'After 1–2 cycles, you\'ll see your average cycle length, '
                            'period duration, and prediction confidence here.',
                      );
                    }
                    return _Insights(stats: stats, cycleLengths: cycleLengths);
                  },
                ),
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
  const _Insights({required this.stats, required this.cycleLengths});

  final CycleStatsSnapshot stats;
  final List<int> cycleLengths;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _MiniStat(
                label: 'Avg cycle',
                value: stats.averageCycleLength == null
                    ? '—'
                    : '${stats.averageCycleLength!.toStringAsFixed(1)}d',
                icon: Icons.autorenew_rounded,
                tone: FlowSafeSectionTone.mint,
              ),
            ),
            const SizedBox(width: Insets.md),
            Expanded(
              child: _MiniStat(
                label: 'Avg period',
                value: stats.averagePeriodDuration == null
                    ? '—'
                    : '${stats.averagePeriodDuration!.toStringAsFixed(1)}d',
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
          titleTrailing: _ConfidencePill(confidence: stats.confidence),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (stats.averageCycleLength != null)
                RichText(
                  text: TextSpan(
                    style: theme.textTheme.bodyLarge,
                    children: [
                      const TextSpan(text: 'Your average cycle length is '),
                      TextSpan(
                        text:
                            '${stats.averageCycleLength!.toStringAsFixed(1)} days',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const TextSpan(text: '.'),
                    ],
                  ),
                )
              else
                Text(
                  'Log at least one more period to compute your average cycle length.',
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
              PeriodDurationRing(average: stats.averagePeriodDuration),
              const SizedBox(width: Insets.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      stats.averagePeriodDuration == null
                          ? 'No period days logged yet.'
                          : 'Typical periods last 3–7 days. The shaded arc shows that range.',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: Insets.md),
        FlowSafeSectionCard(
          tone: FlowSafeSectionTone.white,
          icon: Icons.bar_chart_rounded,
          title: 'Prediction Confidence',
          titleTrailing: _ConfidencePill(confidence: stats.confidence),
          child: Text(
            stats.completedCycles >= 5
                ? 'You have plenty of history — predictions should be reliable.'
                : 'More history improves estimates. (${stats.completedCycles} completed cycle${stats.completedCycles == 1 ? '' : 's'} so far.)',
            style: theme.textTheme.bodyMedium,
          ),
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
