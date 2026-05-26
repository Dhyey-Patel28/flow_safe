import 'package:flutter/material.dart';

import '../../../app/flow_safe_tokens.dart';
import '../../../widgets/flow_safe_app_bar.dart';
import '../../../widgets/flow_safe_empty_state.dart';
import '../../../widgets/flow_safe_illustration.dart';
import '../../../widgets/flow_safe_section_card.dart';

class CrashReportScreen extends StatelessWidget {
  const CrashReportScreen({super.key});

  // Until we have a local crash store, this list is empty by design — we
  // never collect crashes silently in the background.
  static const List<String> _pending = [];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: const FlowSafeAppBar(
        title: 'Manual Crash Report',
        showLockShortcut: false,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          Insets.xl,
          Insets.sm,
          Insets.xl,
          Insets.xxl,
        ),
        children: [
          Text('Manual crash report', style: theme.textTheme.headlineSmall),
          const SizedBox(height: Insets.sm),
          Text(
            'Crash reports are never sent automatically. If something goes '
            'wrong, you can review a report here and choose whether to share it.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: Insets.lg),
          if (_pending.isEmpty)
            const FlowSafeSectionCard(
              tone: FlowSafeSectionTone.white,
              padding: EdgeInsets.zero,
              child: FlowSafeEmptyState(
                illustration: FlowSafeIllustration.done,
                headline: 'All clear',
                body:
                    'Nothing to report. FlowSafe will only show a report if '
                    'you trigger one manually.',
              ),
            )
          else
            FlowSafeSectionCard(
              tone: FlowSafeSectionTone.white,
              icon: Icons.bug_report_outlined,
              title: 'Latest report',
              child: Text(_pending.first, style: theme.textTheme.bodyMedium),
            ),
          const SizedBox(height: Insets.lg),
          FlowSafeSectionCard(
            tone: FlowSafeSectionTone.privacy,
            icon: Icons.shield_outlined,
            title: 'What\'s never included',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                _Bullet('Period logs'),
                _Bullet('Symptoms'),
                _Bullet('Notes'),
                _Bullet('Export files'),
                _Bullet('Personal identifiers'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Bullet extends StatelessWidget {
  const _Bullet(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('•', style: theme.textTheme.bodyMedium),
          const SizedBox(width: Insets.sm),
          Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
  }
}
