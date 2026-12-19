import 'package:flutter/material.dart';

import '../../../app/flow_safe_tokens.dart';
import '../../../widgets/flow_safe_app_bar.dart';

/// The full privacy policy, readable offline. Mirrors docs/PRIVACY.md.
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  static const _sections = <(String, String)>[
    (
      'In short',
      'FlowSafe keeps your records on your phone. There is no account, no '
          'server, no ads, no analytics and no crash reporting. The app does '
          'not ask for internet permission.',
    ),
    (
      'What FlowSafe stores',
      'What you choose to log: period start and flow, pain, notes, '
          'symptoms and your settings. If you turn on the app lock, it also '
          'keeps a salted hash of your PIN, never the PIN itself. Records are '
          'stored encrypted on your phone, and the key lives in the phone\'s '
          'secure storage.',
    ),
    (
      'Daily reminder',
      'Off unless you turn it on. If you do, FlowSafe asks Android or iOS '
          'for permission to show notifications and asks your phone to show '
          'a neutral message at the time you pick. Nothing is sent anywhere, '
          'and the message never mentions periods or dates. Turning it off '
          'or deleting all data cancels it.',
    ),
    (
      'What leaves your phone',
      'Nothing, unless you choose to save a file. Backups (.flowsafe) are '
          'encrypted with a password only you know. Readable files (the '
          'JSON and CSV exports and the appointment summary) are not encrypted, and you choose where they are saved. '
          'FlowSafe cannot read, recover or delete files you save elsewhere.',
    ),
    (
      'Estimates',
      'Estimates are worked out on your phone from your own logs and a small '
          'built-in model of published typical cycles. Nothing is uploaded. '
          'They are rough guides, not medical advice, and must not be used as '
          'contraception.',
    ),
    (
      'App lock',
      'The PIN is a screen lock, not encryption. If you forget it, FlowSafe '
          'cannot recover it; the way back in is to erase FlowSafe\'s data on '
          'this phone.',
    ),
    (
      'Keeping and deleting',
      'Your data stays until you delete it. Delete All Data removes your '
          'records and destroys the encryption key. Files you saved yourself '
          'and your phone\'s own backups are not touched. Recovery options may '
          'set aside copies of your database on this phone until you remove '
          'them.',
    ),
    (
      'Children',
      'FlowSafe is not directed at children and collects nothing from anyone.',
    ),
    (
      'Contact',
      'Questions or concerns: github.com/Dhyey-Patel28/flow_safe/issues. If '
          'this policy changes, the app will say so.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: const FlowSafeAppBar(title: 'Privacy policy'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          Insets.xl,
          Insets.sm,
          Insets.xl,
          Insets.xxl,
        ),
        children: [
          Text(
            'Last updated 18 December 2026',
            style: theme.textTheme.bodySmall,
          ),
          for (final (title, body) in _sections) ...[
            const SizedBox(height: Insets.lg),
            Semantics(
              header: true,
              child: Text(title, style: theme.textTheme.titleMedium),
            ),
            const SizedBox(height: Insets.xs),
            Text(body, style: theme.textTheme.bodyMedium),
          ],
        ],
      ),
    );
  }
}
