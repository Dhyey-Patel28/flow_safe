import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../../app/flow_safe_colors.dart';
import '../../../app/flow_safe_tokens.dart';
import '../../../app/providers.dart';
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
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _go(int next) {
    HapticFeedback.selectionClick();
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
      initialDate: today.subtract(const Duration(days: 14)),
      firstDate: today.subtract(const Duration(days: 365)),
      lastDate: today,
      helpText: 'When did your last period start?',
    );
    if (picked != null) {
      setState(() => _lastPeriodStart = DateUtilsLocal.dateOnly(picked));
    }
  }

  Future<void> _finish() async {
    if (_saving) return;
    setState(() => _saving = true);
    HapticFeedback.lightImpact();

    final settingsRepo = ref.read(settingsRepositoryProvider);
    final logsRepo = ref.read(cycleLogRepositoryProvider);

    if (_lastPeriodStart != null) {
      final now = DateTime.now();
      await logsRepo.upsert(
        CycleDayLog(
          id: _uuid.v4(),
          date: _lastPeriodStart!,
          flowLevel: FlowLevel.medium,
          painLevel: null,
          note: null,
          createdAt: now,
          updatedAt: now,
        ),
      );
    }

    final current = await settingsRepo.read();
    await settingsRepo.update(current.copyWith(onboardingCompleted: true));

    if (!mounted) return;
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
        onPick: _pickFirstCycle,
        onClear: () => setState(() => _lastPeriodStart = null),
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
                    if (_index < pages.length - 1)
                      TextButton(onPressed: _finish, child: const Text('Skip')),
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
    required this.onPick,
    required this.onClear,
    required this.onContinue,
  });

  final DateTime? selected;
  final VoidCallback onPick;
  final VoidCallback onClear;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fmt = DateFormat('MMMM d, y');

    return _OnboardPage(
      illustration: FlowSafeIllustration.calendar,
      headline: 'When was your last period?',
      body:
          'Helping us with even one cycle start unlocks better predictions. '
          'You can skip this and add days later from the Calendar.',
      secondary: TextButton(
        onPressed: onContinue,
        child: const Text('Skip for now'),
      ),
      primary: FilledButton(
        onPressed: onContinue,
        child: Text(selected == null ? 'Continue' : 'Looks right'),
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
              else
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
                    TextButton(onPressed: onClear, child: const Text('Change')),
                  ],
                ),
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
