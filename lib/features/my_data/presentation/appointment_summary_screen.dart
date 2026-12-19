import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/flow_safe_tokens.dart';
import '../../../app/providers.dart';
import '../../../services/backup/user_file_access.dart'
    show ExportCopyLeftException;
import '../../../services/export/appointment_summary_service.dart';
import '../../../widgets/flow_safe_app_bar.dart';
import '../../../widgets/flow_safe_section_card.dart';

/// Preview a short summary of what you logged, then save it as a text file to
/// show or send to a clinician. Notes are left out unless switched on.
class AppointmentSummaryScreen extends ConsumerStatefulWidget {
  const AppointmentSummaryScreen({super.key});

  @override
  ConsumerState<AppointmentSummaryScreen> createState() =>
      _AppointmentSummaryScreenState();
}

class _AppointmentSummaryScreenState
    extends ConsumerState<AppointmentSummaryScreen> {
  int _months = 6;
  bool _notes = false;
  bool _saving = false;

  String _text() {
    final today = ref.read(todayProvider);
    final logs = ref.watch(pastCycleLogsProvider).value ?? const [];
    final symptoms = ref.watch(allSymptomLogsProvider).value ?? const [];
    return const AppointmentSummaryService().build(
      logs: logs,
      symptoms: symptoms,
      start: DateTime(today.year, today.month - _months, today.day),
      end: today,
      includeNotes: _notes,
    );
  }

  Future<void> _save(String text) async {
    final proceed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Save a readable file?'),
        content: const Text(
          'This summary is plain text and is not encrypted. Anyone or any '
          'app that can open the place you save it can read it. FlowSafe '
          'can\'t take it back afterwards.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save anyway'),
          ),
        ],
      ),
    );
    if (proceed != true || !mounted) return;
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final name =
          'flowsafe-summary-${DateFormat('yyyy-MM-dd').format(ref.read(todayProvider))}.txt';
      final saved = await ref
          .read(userFileAccessProvider)
          .save(name, Uint8List.fromList(utf8.encode(text)));
      if (saved) {
        messenger.showSnackBar(const SnackBar(content: Text('Summary saved.')));
      }
    } on ExportCopyLeftException catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            '${e.saved ? 'Summary saved, but' : 'Not saved, and'} FlowSafe '
            'couldn\'t remove its temporary readable copy. It will try again '
            'the next time FlowSafe opens.',
          ),
        ),
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('The file could not be saved.')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ready =
        ref.watch(pastCycleLogsProvider).hasValue &&
        ref.watch(allSymptomLogsProvider).hasValue;
    final text = ready ? _text() : '';
    return Scaffold(
      appBar: const FlowSafeAppBar(title: 'Appointment summary'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          Insets.xl,
          Insets.sm,
          Insets.xl,
          Insets.xxl,
        ),
        children: [
          Text(
            'A short summary of what you logged, made on this phone. Check it '
            'before you share it. Nothing is sent anywhere unless you save '
            'the file and send it yourself.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: Insets.lg),
          Wrap(
            spacing: Insets.sm,
            children: [
              for (final m in const [3, 6, 12])
                ChoiceChip(
                  label: Text('Last $m months'),
                  selected: _months == m,
                  onSelected: (_) => setState(() => _months = m),
                ),
            ],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Include my notes'),
            subtitle: const Text('Off by default. Notes can be personal.'),
            value: _notes,
            onChanged: (v) => setState(() => _notes = v),
          ),
          const SizedBox(height: Insets.sm),
          FlowSafeSectionCard(
            tone: FlowSafeSectionTone.white,
            child: SelectableText(
              ready
                  ? text
                  : 'Your logs could not be read yet, so no summary is shown. '
                        'A summary made from partial data could mislead.',
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
            ),
          ),
          const SizedBox(height: Insets.lg),
          FilledButton.icon(
            onPressed: _saving || !ready ? null : () => _save(text),
            icon: const Icon(Icons.save_alt_rounded),
            label: const Text('Save as a text file'),
          ),
        ],
      ),
    );
  }
}
