import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/flow_safe_tokens.dart';
import '../../../app/providers.dart';
import '../../../data/local_db/date_utils_local.dart';
import '../../../data/models/flow_level.dart';
import '../../../services/logging/range_log_service.dart';
import '../../../widgets/flow_safe_app_bar.dart';
import '../../../widgets/flow_safe_section_card.dart';

/// Catch up on a period in one go: pick the first and last day and a flow
/// level. Days that already have an entry are left alone.
class LogRangeScreen extends ConsumerStatefulWidget {
  const LogRangeScreen({super.key});

  @override
  ConsumerState<LogRangeScreen> createState() => _LogRangeScreenState();
}

class _LogRangeScreenState extends ConsumerState<LogRangeScreen> {
  late DateTime _start;
  late DateTime _end;
  FlowLevel _level = FlowLevel.medium;
  bool _saving = false;
  String? _problem;

  @override
  void initState() {
    super.initState();
    final today = DateUtilsLocal.dateOnly(ref.read(todayProvider));
    _end = today;
    _start = DateTime(today.year, today.month, today.day - 4);
  }

  Future<void> _pick({required bool start}) async {
    final today = DateUtilsLocal.dateOnly(ref.read(todayProvider));
    final picked = await showDatePicker(
      context: context,
      initialDate: start ? _start : _end,
      firstDate: DateTime(today.year - 3),
      lastDate: today,
      helpText: start ? 'First day of bleeding' : 'Last day of bleeding',
    );
    if (picked == null) return;
    setState(() {
      _problem = null;
      if (start) {
        _start = picked;
        if (_end.isBefore(_start)) _end = _start;
      } else {
        _end = picked;
        if (_end.isBefore(_start)) _start = _end;
      }
    });
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _problem = null;
    });
    try {
      final result =
          await RangeLogService(
            repository: ref.read(cycleLogRepositoryProvider),
          ).logRange(
            start: _start,
            end: _end,
            level: _level,
            today: ref.read(todayProvider),
          );
      if (!mounted) return;
      final skipped = result.skipped == 0
          ? ''
          : ' ${result.skipped} day${result.skipped == 1 ? ' already had' : 's already had'} '
                'an entry and ${result.skipped == 1 ? 'was' : 'were'} left as '
                'it is.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Logged ${result.added} day${result.added == 1 ? '' : 's'}.'
            '$skipped',
          ),
        ),
      );
      Navigator.of(context).pop();
    } on ArgumentError catch (e) {
      if (mounted) setState(() => _problem = e.message.toString());
    } catch (_) {
      if (mounted) {
        setState(() => _problem = 'Could not save. Nothing was changed.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fmt = DateFormat('EEE, d MMM y');
    final days = DateUtilsLocal.daysBetween(_start, _end) + 1;
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: const FlowSafeAppBar(title: 'Log several days'),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(
            Insets.xl,
            Insets.sm,
            Insets.xl,
            Insets.xxl,
          ),
          children: [
            Text(
              'Catching up on a period? Choose the first and last day of '
              'bleeding and a flow level. Days you already logged stay as they '
              'are. You can edit any day afterwards.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: Insets.lg),
            FlowSafeSectionCard(
              tone: FlowSafeSectionTone.white,
              child: Material(
                color: Colors.transparent,
                child: Column(
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('First day'),
                      subtitle: Text(fmt.format(_start)),
                      trailing: const Icon(Icons.edit_calendar_outlined),
                      onTap: () => _pick(start: true),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Last day'),
                      subtitle: Text(fmt.format(_end)),
                      trailing: const Icon(Icons.edit_calendar_outlined),
                      onTap: () => _pick(start: false),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: Insets.lg),
            Text('Flow on these days', style: theme.textTheme.titleMedium),
            const SizedBox(height: Insets.sm),
            Wrap(
              spacing: Insets.sm,
              runSpacing: Insets.sm,
              children: [
                for (final l in FlowLevel.values.where(
                  (l) => l != FlowLevel.none,
                ))
                  ChoiceChip(
                    label: Text(l.label),
                    selected: _level == l,
                    onSelected: (_) => setState(() => _level = l),
                  ),
              ],
            ),
            const SizedBox(height: Insets.lg),
            Text(
              '$days day${days == 1 ? '' : 's'} selected.',
              style: theme.textTheme.bodyMedium,
            ),
            if (_problem != null) ...[
              const SizedBox(height: Insets.sm),
              Text(
                _problem!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
            const SizedBox(height: Insets.lg),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: const Text('Log these days'),
            ),
          ],
        ),
      ),
    );
  }
}
