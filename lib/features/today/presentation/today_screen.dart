import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../../app/flow_safe_colors.dart';
import '../../../app/flow_safe_tokens.dart';
import '../../../app/providers.dart';
import '../../../data/local_db/date_utils_local.dart';
import '../../../data/models/cycle_day_log.dart';
import '../../../data/models/cycle_prediction.dart';
import '../../../data/models/flow_level.dart';
import '../../../widgets/flow_safe_app_bar.dart';
import '../../../widgets/flow_safe_day_sheet.dart';
import '../../../widgets/flow_safe_section_card.dart';

class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  static const _uuid = Uuid();

  Future<void> _onLevelTapped(
    BuildContext context,
    WidgetRef ref,
    FlowLevel level,
    CycleDayLog? existing,
  ) async {
    HapticFeedback.lightImpact();
    final repo = ref.read(cycleLogRepositoryProvider);
    final today = DateUtilsLocal.dateOnly(DateTime.now());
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
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('${level.label} logged for today')));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final today = DateUtilsLocal.dateOnly(DateTime.now());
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
                _CycleDayHero(cycleDay: cycleDayAsync.value),
                const SizedBox(height: Insets.xl),
                Text(
                  'How is your flow today?',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: Insets.md),
                _FlowGrid(
                  selected: selectedLevel,
                  onTap: (level) =>
                      _onLevelTapped(context, ref, level, logAsync.value),
                ),
                const SizedBox(height: Insets.lg),
                _AddDetailRow(
                  hasNote: (logAsync.value?.note ?? '').isNotEmpty,
                  hasPain: logAsync.value?.painLevel != null,
                  onTap: () => FlowSafeDaySheet.show(context, date: today),
                ),
                const SizedBox(height: Insets.xl),
                _PredictionStrip(prediction: predictionAsync),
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
  const _CycleDayHero({required this.cycleDay});

  final int? cycleDay;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final hasDay = cycleDay != null;

    return Container(
      padding: const EdgeInsets.all(Insets.xl),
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
          Container(
            width: 64,
            height: 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: theme.colorScheme.primary,
              shape: BoxShape.circle,
            ),
            child: AnimatedSwitcher(
              duration: Motion.base,
              transitionBuilder: (child, animation) =>
                  FadeTransition(opacity: animation, child: child),
              child: Text(
                hasDay ? '$cycleDay' : '—',
                key: ValueKey(cycleDay),
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: theme.colorScheme.onPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(width: Insets.lg),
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
                      ? 'Tracked from your last logged period start.'
                      : 'Log a period start to see your cycle day here.',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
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
    return FlowSafeSectionCard(
      tone: FlowSafeSectionTone.white,
      padding: const EdgeInsets.all(Insets.lg),
      child: GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: Insets.md,
        crossAxisSpacing: Insets.md,
        childAspectRatio: 1.2,
        children: [
          for (final level in FlowLevel.values)
            _FlowTile(
              level: level,
              isSelected: selected == level,
              onTap: () => onTap(level),
            ),
        ],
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
    final scale = isSelected && !disable ? 0.97 : 1.0;

    return AnimatedScale(
      scale: scale,
      duration: Motion.fast,
      curve: Motion.gentle,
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
              duration: Motion.fast,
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
                        duration: Motion.base,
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
                                color: theme.colorScheme.primary,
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
                        Icon(
                          Icons.water_drop_rounded,
                          color: level.flowForeground,
                          size: 26,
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

  final AsyncValue<CyclePrediction> prediction;

  @override
  State<_PredictionStrip> createState() => _PredictionStripState();
}

class _PredictionStripState extends State<_PredictionStrip> {
  bool _expanded = false;

  String _windowText(CyclePrediction p) {
    final fmt = DateFormat('MMM d');
    final monthFmt = DateFormat('MMM');
    final sameMonth = p.predictedStartMin.month == p.predictedStartMax.month;
    if (sameMonth) {
      return '${monthFmt.format(p.predictedStartMin)} '
          '${p.predictedStartMin.day}–${p.predictedStartMax.day}';
    }
    return '${fmt.format(p.predictedStartMin)} – ${fmt.format(p.predictedStartMax)}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FlowSafeSectionCard(
      tone: FlowSafeSectionTone.prediction,
      onTap: () => setState(() => _expanded = !_expanded),
      child: AnimatedSwitcher(
        duration: Motion.base,
        switchInCurve: Motion.gentle,
        child: widget.prediction.when(
          loading: () => Row(
            key: const ValueKey('loading'),
            children: [
              Container(
                padding: const EdgeInsets.all(Insets.sm),
                decoration: const BoxDecoration(
                  color: FlowSafeColors.predictionIconBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.auto_awesome_rounded,
                  color: FlowSafeColors.sage,
                  size: 22,
                ),
              ),
              const SizedBox(width: Insets.md),
              Text(
                'Calculating prediction…',
                style: theme.textTheme.titleMedium,
              ),
            ],
          ),
          error: (_, _) => Text(
            'Prediction unavailable',
            key: const ValueKey('error'),
            style: theme.textTheme.titleMedium,
          ),
          data: (p) => Column(
            key: ValueKey('data-$_expanded'),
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
                      Icons.auto_awesome_rounded,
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
                          'Up next: ${_windowText(p)}',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: FlowSafeColors.textOnPrediction,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '${p.confidence.label} confidence · on-device',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  AnimatedRotation(
                    duration: Motion.fast,
                    turns: _expanded ? 0.5 : 0,
                    child: Icon(
                      Icons.expand_more_rounded,
                      color: FlowSafeColors.sage,
                    ),
                  ),
                ],
              ),
              AnimatedSize(
                duration: Motion.base,
                curve: Motion.gentle,
                child: !_expanded
                    ? const SizedBox.shrink()
                    : Padding(
                        padding: const EdgeInsets.only(top: Insets.md),
                        child: Text(
                          p.explanation,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
