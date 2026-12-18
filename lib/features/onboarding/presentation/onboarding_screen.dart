import '../../../services/haptics/haptics_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../../app/flow_safe_colors.dart';
import '../../../app/flow_safe_tokens.dart';
import '../../../app/providers.dart';
import '../../../app/settings_sync.dart';
import '../../../core/constants/app_constants.dart';
import '../../../data/local_db/date_utils_local.dart';
import '../../../data/models/cycle_day_log.dart';
import '../../../data/models/flow_level.dart';
import '../../../widgets/flow_safe_illustration.dart';
import '../../../widgets/flow_safe_section_card.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _controller = PageController();
  static const _uuid = Uuid();

  int _index = 0;
  DateTime? _lastPeriodStart;
  FlowLevel? _lastPeriodFlow;
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _go(int next) {
    Haptics.selection(context);
    setState(() => _index = next);
    _controller.animateToPage(
      next,
      duration: Motion.base,
      curve: Motion.gentle,
    );
  }

  Future<void> _pickFirstCycle() async {
    final today = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _lastPeriodStart ?? today.subtract(const Duration(days: 14)),
      firstDate: today.subtract(const Duration(days: 365)),
      lastDate: today,
      helpText: 'When did your last period start?',
    );
    if (picked != null) {
      setState(() => _lastPeriodStart = DateUtilsLocal.dateOnly(picked));
    }
  }

  void _clearFirstCycle() => setState(() {
    _lastPeriodStart = null;
    _lastPeriodFlow = null;
  });

  Future<void> _finish({bool saveFirstCycle = true}) async {
    if (_saving) return;
    setState(() => _saving = true);
    Haptics.confirm(context);

    final settingsRepo = ref.read(settingsRepositoryProvider);
    final logsRepo = ref.read(cycleLogRepositoryProvider);

    final start = _lastPeriodStart;
    final flow = _lastPeriodFlow;
    // Never overwrite a day that already holds data (for example one that
    // was just restored from a backup).
    var kept = false;
    try {
      if (saveFirstCycle && start != null && flow != null) {
        final now = DateTime.now();
        kept = !await logsRepo.insertIfDayIsFree(
          CycleDayLog(
            id: _uuid.v4(),
            date: start,
            flowLevel: flow,
            painLevel: null,
            note: null,
            createdAt: now,
            updatedAt: now,
          ),
        );
      }

      final current = await settingsRepo.read();
      await settingsRepo.update(current.copyWith(onboardingCompleted: true));
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'FlowSafe couldn\'t finish setting up. Please try again.',
          ),
        ),
      );
      return;
    }

    // The router decides from appSettingsProvider. Navigating before that
    // reports the change would send this screen straight back to onboarding,
    // so wait for it (briefly). Everything is already saved by now.
    final settled = await waitForSettingsToSettle(ref);
    if (!mounted) return;
    if (!settled) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Your setup was saved, but this screen is slow to refresh. '
            'Close and reopen FlowSafe to continue.',
          ),
        ),
      );
      return;
    }
    if (kept) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'You already had a log for ${DateFormat.MMMd().format(start!)}, '
            'so it was kept as it was.',
          ),
        ),
      );
    }
    context.go('/today');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pages = <Widget>[
      _WelcomePage(onContinue: () => _go(1)),
      _PrivacyPage(onContinue: () => _go(2)),
      _FirstCyclePage(
        selected: _lastPeriodStart,
        flow: _lastPeriodFlow,
        onPick: _pickFirstCycle,
        onFlow: (f) {
          Haptics.selection(context);
          setState(() => _lastPeriodFlow = f);
        },
        onSkip: () {
          _clearFirstCycle();
          _go(3);
        },
        onContinue: () => _go(3),
      ),
      _ReadyPage(saving: _saving, onStart: _finish),
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: theme.brightness == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Insets.xl,
                  Insets.lg,
                  Insets.lg,
                  Insets.sm,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _ProgressDots(count: pages.length, index: _index),
                    ),
                    // Skipping the whole introduction saves nothing.
                    if (_index < pages.length - 1)
                      TextButton(
                        onPressed: () => _finish(saveFirstCycle: false),
                        child: const Text('Skip'),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: PageView(
                  controller: _controller,
                  onPageChanged: (i) => setState(() => _index = i),
                  children: pages,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProgressDots extends StatelessWidget {
  const _ProgressDots({required this.count, required this.index});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: Motion.base,
            curve: Motion.gentle,
            margin: const EdgeInsets.only(right: 6),
            width: i == index ? 22 : 6,
            height: 6,
            decoration: BoxDecoration(
              color: i == index
                  ? theme.colorScheme.primary
                  : theme.colorScheme.primary.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(Radii.pill),
            ),
          ),
      ],
    );
  }
}

class _OnboardPage extends StatelessWidget {
  const _OnboardPage({
    required this.illustration,
    required this.headline,
    required this.body,
    required this.primary,
    this.secondary,
    this.extraContent = const [],
  });

  final FlowSafeIllustration illustration;
  final String headline;
  final String body;
  final List<Widget> extraContent;
  final Widget primary;
  final Widget? secondary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Insets.xl,
        Insets.lg,
        Insets.xl,
        Insets.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(height: Insets.lg),
                  FlowSafeIllustrationView(illustration, size: 180),
                  const SizedBox(height: Insets.xxl),
                  Text(
                    headline,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: Insets.md),
                  Text(
                    body,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: Insets.xxl),
                  ...extraContent,
                ],
              ),
            ),
          ),
          ?secondary,
          if (secondary != null) const SizedBox(height: Insets.sm),
          primary,
        ],
      ),
    );
  }
}

class _WelcomePage extends StatelessWidget {
  const _WelcomePage({required this.onContinue});

  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    return _OnboardPage(
      illustration: FlowSafeIllustration.welcome,
      headline: 'Welcome to ${AppConstants.appName}',
      body:
          'A gentle, private companion for tracking your cycle. '
          'Everything stays on this device — no accounts, no cloud.',
      primary: FilledButton(
        onPressed: onContinue,
        child: const Text('Get started'),
      ),
      // People who deleted their data or moved to a new phone can bring
      // their history back before setting anything up.
      secondary: TextButton.icon(
        onPressed: () => context.push('/import?from=welcome'),
        icon: const Icon(Icons.settings_backup_restore_rounded),
        label: const Text('Restore from a backup'),
      ),
    );
  }
}

class _PrivacyPage extends StatelessWidget {
  const _PrivacyPage({required this.onContinue});

  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final items = const [
      ('No account needed', Icons.person_off_outlined),
      ('No cloud or analytics', Icons.cloud_off_rounded),
      ('No tracking or ads', Icons.shield_outlined),
      ('Export only when you choose', Icons.lock_outline_rounded),
    ];

    return _OnboardPage(
      illustration: FlowSafeIllustration.privacy,
      headline: 'Your data stays with you',
      body: 'FlowSafe is built so your patterns never leave your phone.',
      primary: FilledButton(
        onPressed: onContinue,
        child: const Text('Sounds good'),
      ),
      extraContent: [
        FlowSafeSectionCard(
          tone: FlowSafeSectionTone.privacy,
          padding: const EdgeInsets.all(Insets.lg),
          child: Column(
            children: [
              for (final (label, icon) in items)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: Insets.sm),
                  child: Row(
                    children: [
                      Icon(icon, color: FlowSafeColors.sage, size: 20),
                      const SizedBox(width: Insets.md),
                      Expanded(child: Text(label)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FirstCyclePage extends StatelessWidget {
  const _FirstCyclePage({
    required this.selected,
    required this.flow,
    required this.onPick,
    required this.onFlow,
    required this.onSkip,
    required this.onContinue,
  });

  final DateTime? selected;
  final FlowLevel? flow;
  final VoidCallback onPick;
  final ValueChanged<FlowLevel> onFlow;
  final VoidCallback onSkip;
  final VoidCallback onContinue;

  static const _choices = [
    FlowLevel.light,
    FlowLevel.medium,
    FlowLevel.heavy,
    FlowLevel.veryHeavy,
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fmt = DateFormat('MMMM d, y');
    final ready = selected != null && flow != null;

    return _OnboardPage(
      illustration: FlowSafeIllustration.calendar,
      headline: 'When was your last period?',
      body:
          'Adding your last period start gives FlowSafe a starting point. '
          'It stays on this device. You can skip this and add days later '
          'from the Calendar.',
      secondary: TextButton(
        onPressed: onSkip,
        child: const Text('Skip for now'),
      ),
      primary: FilledButton(
        // A date without a flow level isn't saved, so don't pretend it is.
        onPressed: selected == null || ready ? onContinue : null,
        child: Text(ready ? 'Looks right' : 'Continue'),
      ),
      extraContent: [
        FlowSafeSectionCard(
          tone: FlowSafeSectionTone.cream,
          padding: const EdgeInsets.all(Insets.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (selected == null)
                OutlinedButton.icon(
                  onPressed: onPick,
                  icon: const Icon(Icons.calendar_today_rounded),
                  label: const Text('Choose a start date'),
                )
              else ...[
                Row(
                  children: [
                    Icon(
                      Icons.water_drop_rounded,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: Insets.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Last period start',
                            style: theme.textTheme.labelMedium,
                          ),
                          Text(
                            fmt.format(selected!),
                            style: theme.textTheme.titleMedium,
                          ),
                        ],
                      ),
                    ),
                    TextButton(onPressed: onPick, child: const Text('Change')),
                  ],
                ),
                const SizedBox(height: Insets.lg),
                Text(
                  'How heavy was it that day?',
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: Insets.xs),
                Text(
                  'Your best guess is fine. You can change it later.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: Insets.md),
                Wrap(
                  spacing: Insets.sm,
                  runSpacing: Insets.sm,
                  children: [
                    for (final level in _choices)
                      ChoiceChip(
                        label: Text(level.label),
                        selected: flow == level,
                        selectedColor: level.flowBackground,
                        labelStyle: flow == level
                            ? TextStyle(color: level.flowForeground)
                            : null,
                        onSelected: (_) => onFlow(level),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ReadyPage extends StatelessWidget {
  const _ReadyPage({required this.onStart, required this.saving});

  final VoidCallback onStart;
  final bool saving;

  @override
  Widget build(BuildContext context) {
    return _OnboardPage(
      illustration: FlowSafeIllustration.done,
      headline: 'You\'re all set',
      body:
          'Tap a flow level on Today, or pick a day on the Calendar — '
          'your patterns stay private and on your device.',
      primary: FilledButton(
        onPressed: saving ? null : onStart,
        child: saving
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation(Colors.white),
                ),
              )
            : const Text('Start tracking'),
      ),
    );
  }
}
