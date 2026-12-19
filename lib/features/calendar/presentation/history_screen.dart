import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/flow_safe_tokens.dart';
import '../../../app/providers.dart';
import '../../../data/local_db/date_utils_local.dart';
import '../../../data/models/cycle_day_log.dart';
import '../../../widgets/flow_safe_app_bar.dart';
import '../../../widgets/flow_safe_day_sheet.dart';
import '../../../widgets/flow_safe_empty_state.dart';
import '../../../widgets/flow_safe_illustration.dart';
import 'calendar_screen.dart' show LogRow, hasLoggedContent;

/// Every day you have logged, newest first, grouped by month. Filter by year
/// to find an older entry. Nothing here leaves the device.
class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  /// Null shows every year.
  int? _year;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final logsAsync = ref.watch(allCycleLogsProvider);
    final symptomDates = {
      for (final s in ref.watch(allSymptomLogsProvider).value ?? const [])
        DateUtilsLocal.dateOnly(s.date),
    };
    return Scaffold(
      appBar: const FlowSafeAppBar(title: 'All logs'),
      body: logsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(Insets.xl),
            child: FlowSafeEmptyState(
              illustration: FlowSafeIllustration.empty,
              headline: 'Could not load your logs',
              body:
                  'Your logs are stored on this phone. Try loading them '
                  'again.',
              cta: FilledButton(
                onPressed: () => ref.invalidate(allCycleLogsProvider),
                child: const Text('Try again'),
              ),
            ),
          ),
        ),
        data: (all) {
          final logged = {
            for (final l in all)
              if (hasLoggedContent(l)) DateUtilsLocal.dateOnly(l.date),
          };
          final logs = [
            for (final l in all)
              if (hasLoggedContent(l)) l,
            // Days with only symptoms still belong in the history.
            for (final d in symptomDates)
              if (!logged.contains(d))
                CycleDayLog(
                  id: 'symptoms-$d',
                  date: d,
                  flowLevel: null,
                  createdAt: d,
                  updatedAt: d,
                ),
          ]..sort((a, b) => b.date.compareTo(a.date));
          if (logs.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(Insets.xl),
                child: FlowSafeEmptyState(
                  illustration: FlowSafeIllustration.empty,
                  headline: 'No logs yet',
                  body: 'Days you log will show up here.',
                ),
              ),
            );
          }
          final years = {for (final l in logs) l.date.year}.toList()
            ..sort((a, b) => b.compareTo(a));
          // A year whose logs were all removed falls back to "All".
          final year = years.contains(_year) ? _year : null;
          final shown = [
            for (final l in logs)
              if (year == null || l.date.year == year) l,
          ];
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              Insets.lg,
              Insets.sm,
              Insets.lg,
              Insets.xxl,
            ),
            children: [
              if (years.length > 1)
                Padding(
                  padding: const EdgeInsets.only(bottom: Insets.md),
                  child: Wrap(
                    spacing: Insets.sm,
                    runSpacing: Insets.xs,
                    children: [
                      ChoiceChip(
                        label: const Text('All'),
                        selected: year == null,
                        onSelected: (_) => setState(() => _year = null),
                      ),
                      for (final y in years)
                        ChoiceChip(
                          label: Text('$y'),
                          selected: year == y,
                          onSelected: (_) => setState(() => _year = y),
                        ),
                    ],
                  ),
                ),
              ..._grouped(context, theme, shown, symptomDates),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _grouped(
    BuildContext context,
    ThemeData theme,
    List<CycleDayLog> logs,
    Set<DateTime> symptomDates,
  ) {
    final out = <Widget>[];
    String? current;
    for (final log in logs) {
      final key = DateFormat('MMMM y').format(log.date);
      if (key != current) {
        current = key;
        out.add(
          Padding(
            padding: const EdgeInsets.only(top: Insets.md, bottom: Insets.sm),
            child: Semantics(
              header: true,
              child: Text(key, style: theme.textTheme.titleMedium),
            ),
          ),
        );
      }
      out.add(
        Padding(
          padding: const EdgeInsets.only(bottom: Insets.sm),
          child: LogRow(
            date: log.date,
            level: log.flowLevel,
            hasNote: (log.note ?? '').isNotEmpty,
            hasPain: log.painLevel != null,
            hasSymptoms: symptomDates.contains(
              DateUtilsLocal.dateOnly(log.date),
            ),
            onTap: () => FlowSafeDaySheet.show(context, date: log.date),
          ),
        ),
      );
    }
    return out;
  }
}
