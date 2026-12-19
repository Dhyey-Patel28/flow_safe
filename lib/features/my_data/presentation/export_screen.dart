import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/flow_safe_colors.dart';
import '../../../app/flow_safe_tokens.dart';
import '../../../app/providers.dart';
import '../../../services/backup/user_file_access.dart'
    show ExportCopyLeftException;
import '../../../widgets/flow_safe_app_bar.dart';
import '../../../widgets/flow_safe_list_tile.dart';
import '../../../widgets/flow_safe_section_card.dart';

class ExportScreen extends ConsumerStatefulWidget {
  const ExportScreen({super.key});

  @override
  ConsumerState<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends ConsumerState<ExportScreen> {
  bool _busy = false;

  Future<void> _exportReadable(String kind) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.lock_open_rounded),
        title: const Text('This file won\'t be protected'),
        content: Text(
          'A $kind file is not encrypted. Anyone, or any app or cloud '
          'service, that can open the place you save it will be able to read '
          'your period history, symptoms and notes.\n\n'
          'If you only want a safe copy to restore later, use the encrypted '
          'backup instead.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save anyway'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busy = true);
    final backups = ref.read(backupServiceProvider);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final Uint8List bytes;
      final String name;
      if (kind == 'CSV') {
        bytes = await backups.exportCsv();
        name = backups.suggestedFileName('csv');
      } else {
        bytes = await backups.exportJson();
        name = backups.suggestedFileName('json');
      }
      final saved = await ref.read(userFileAccessProvider).save(name, bytes);
      if (saved) {
        messenger.showSnackBar(SnackBar(content: Text('$kind file saved.')));
      }
    } on ExportCopyLeftException catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            '${e.saved ? '$kind file saved, but' : 'Not saved, and'} '
            'FlowSafe couldn\'t remove its temporary readable copy. It will '
            'try again the next time FlowSafe opens.',
          ),
        ),
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('The file could not be saved. Nothing was changed.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: const FlowSafeAppBar(title: 'Export Data'),
      body: AbsorbPointer(
        absorbing: _busy,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            Insets.xl,
            Insets.sm,
            Insets.xl,
            Insets.xxl,
          ),
          children: [
            Text(
              'Take your data with you',
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: Insets.sm),
            Text(
              'Nothing is ever sent anywhere automatically. You choose where '
              'each file is saved.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: Insets.lg),
            FlowSafeSectionCard(
              tone: FlowSafeSectionTone.privacy,
              icon: Icons.shield_outlined,
              title: 'Encrypted backup',
              titleTrailing: const _Pill(text: 'Recommended'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'A password-protected file you can keep anywhere: '
                    'another phone, a computer, or cloud storage. Only '
                    'someone with the password can open it. Use it to '
                    'restore your history later.',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: Insets.lg),
                  FilledButton.icon(
                    onPressed: () => context.push('/export/backup'),
                    icon: const Icon(Icons.lock_outline_rounded),
                    label: const Text('Create encrypted backup'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: Insets.xl),
            Text('Readable copies', style: theme.textTheme.titleMedium),
            const SizedBox(height: Insets.xs),
            Text(
              'Not encrypted. Useful for spreadsheets or your own records.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: Insets.md),
            FlowSafeSectionCard(
              tone: FlowSafeSectionTone.white,
              padding: const EdgeInsets.symmetric(
                horizontal: Insets.sm,
                vertical: Insets.sm,
              ),
              child: Column(
                children: [
                  FlowSafeListTile(
                    icon: Icons.table_chart_outlined,
                    iconBg: FlowSafeColors.insightMint,
                    iconColor: FlowSafeColors.sage,
                    title: 'Spreadsheet (CSV)',
                    subtitle:
                        'One row per logged day (flow, pain and notes; not symptoms). Opens '
                        'in Excel, Sheets or Numbers.',
                    onTap: () => _exportReadable('CSV'),
                  ),
                  const Divider(height: 1, indent: Insets.huge),
                  FlowSafeListTile(
                    icon: Icons.data_object_rounded,
                    iconBg: FlowSafeColors.insightBlue,
                    iconColor: FlowSafeColors.iconAccentBlue,
                    title: 'Data file (JSON)',
                    subtitle: 'Everything you recorded, in an open format.',
                    onTap: () => _exportReadable('JSON'),
                  ),
                ],
              ),
            ),
            if (_busy) ...[
              const SizedBox(height: Insets.lg),
              const LinearProgressIndicator(),
            ],
            const SizedBox(height: Insets.lg),
            FlowSafeSectionCard(
              tone: FlowSafeSectionTone.cream,
              icon: Icons.inventory_2_outlined,
              title: 'What\'s included',
              child: Text(
                'Every day you have logged (flow, pain and notes), symptoms, '
                'and your settings. Never included: the key that protects '
                'your data on this phone.',
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Insets.sm, vertical: 2),
      decoration: BoxDecoration(
        color: FlowSafeColors.navPill,
        borderRadius: BorderRadius.circular(Radii.pill),
      ),
      child: Text(
        text,
        style: theme.textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.w700,
          color: FlowSafeColors.sageInk,
        ),
      ),
    );
  }
}
