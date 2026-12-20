import '../services/haptics/haptics_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../app/flow_safe_tokens.dart';
import '../app/providers.dart';
import '../data/local_db/date_utils_local.dart';
import '../data/models/cycle_day_log.dart';
import '../data/models/flow_level.dart';
import '../data/models/symptoms.dart';

/// Bottom sheet that lets the user log flow level, pain (1-10), and a short
/// note for any calendar day. Saves all three fields in one upsert.
///
/// Use [FlowSafeDaySheet.show] to present it; it returns the saved
/// [CycleDayLog] (or `null` if dismissed).
class FlowSafeDaySheet extends ConsumerStatefulWidget {
  const FlowSafeDaySheet._({required this.date});

  final DateTime date;

  static Future<CycleDayLog?> show(
    BuildContext context, {
    required DateTime date,
  }) {
    // A toast from a previous action would sit on top of the Save button.
    ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
    return showModalBottomSheet<CycleDayLog?>(
      context: context,
      isScrollControlled: true,
      builder: (_) => FlowSafeDaySheet._(date: DateUtilsLocal.dateOnly(date)),
    );
  }

  @override
  ConsumerState<FlowSafeDaySheet> createState() => _FlowSafeDaySheetState();
}

class _FlowSafeDaySheetState extends ConsumerState<FlowSafeDaySheet> {
  static const _uuid = Uuid();

  FlowLevel? _flowLevel;
  int? _painLevel;
  late final TextEditingController _noteCtrl;

  /// Symptom id to severity (1-3), as chosen in this sheet.
  final Map<String, int> _symptoms = {};
  bool _symptomsLoaded = false;
  bool _symptomsFailed = false;

  CycleDayLog? _initial;
  bool _hydrated = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _noteCtrl = TextEditingController();
    _loadSymptoms();
  }

  Future<void> _loadSymptoms() async {
    try {
      final rows = await ref
          .read(symptomRepositoryProvider)
          .listForDate(widget.date);
      if (!mounted) return;
      setState(() {
        for (final r in rows) {
          _symptoms[r.symptomId] = r.severity;
        }
        _symptomsLoaded = true;
      });
    } catch (_) {
      // Symptoms stay untouched: the rest of the day can still be saved.
      if (mounted) setState(() => _symptomsFailed = true);
    }
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  void _hydrate(CycleDayLog? log) {
    if (_hydrated) return;
    _hydrated = true;
    _initial = log;
    if (log != null) {
      _flowLevel = log.flowLevel;
      _painLevel = log.painLevel;
      _noteCtrl.text = log.note ?? '';
    }
  }

  Future<void> _save() async {
    // Saving writes the whole day, so it must start from what is stored.
    if (_saving || !_hydrated || !(_symptomsLoaded || _symptomsFailed)) return;
    setState(() => _saving = true);
    Haptics.confirm(context);

    final repo = ref.read(cycleLogRepositoryProvider);
    final note = _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim();

    // Symptoms and the day itself are saved together: if anything fails,
    // nothing about this day changes.
    final CycleDayLog? saved;
    try {
      saved = await ref.read(atomicRunnerProvider)<CycleDayLog?>(() async {
        if (_symptomsLoaded) {
          await ref
              .read(symptomRepositoryProvider)
              .replaceForDate(widget.date, Map.of(_symptoms));
        }
        // Nothing recorded means the day is not logged. Never store an empty
        // row, and never turn "not chosen" into an explicit "No flow".
        if (_flowLevel == null && _painLevel == null && note == null) {
          if (_initial != null) await repo.deleteForDate(widget.date);
          return null;
        }
        final now = DateTime.now();
        final log = CycleDayLog(
          id: _initial?.id ?? _uuid.v4(),
          date: widget.date,
          flowLevel: _flowLevel,
          painLevel: _painLevel,
          note: note,
          createdAt: _initial?.createdAt ?? now,
          updatedAt: now,
        );
        await repo.upsert(log);
        return log;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Couldn\'t save this day. Nothing was changed.'),
        ),
      );
      return;
    }

    if (!mounted) return;
    Navigator.of(context).pop(saved);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dateFmt = DateFormat('EEEE, MMMM d');
    final logAsync = ref.watch(cycleLogForDateProvider(widget.date));
    logAsync.whenData(_hydrate);

    final viewInsets = MediaQuery.viewInsetsOf(context);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: viewInsets.bottom),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            Insets.xl,
            Insets.sm,
            Insets.xl,
            Insets.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Hero(
                tag: 'day-sheet-${widget.date.toIso8601String()}',
                child: Material(
                  color: Colors.transparent,
                  child: Text(
                    dateFmt.format(widget.date),
                    style: theme.textTheme.titleLarge,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Logged only on this device',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              if (!_hydrated) ...[
                const SizedBox(height: Insets.md),
                Text(
                  logAsync.hasError
                      ? 'This day couldn\'t be loaded, so it can\'t be edited '
                            'right now. Nothing was changed.'
                      : 'Loading this day…',
                  style: theme.textTheme.bodyMedium,
                ),
              ],
              const SizedBox(height: Insets.xl),
              _SectionHeader(label: 'Flow'),
              const SizedBox(height: Insets.sm),
              AbsorbPointer(
                absorbing: !_hydrated,
                child: _FlowChips(
                  selected: _flowLevel,
                  onChanged: (l) {
                    Haptics.selection(context);
                    setState(() => _flowLevel = l);
                  },
                ),
              ),
              const SizedBox(height: Insets.xl),
              _SectionHeader(
                label: 'Pain',
                trailing: _painLevel == null
                    ? null
                    : Text(
                        '${_painLevel!} / 10',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
              const SizedBox(height: 2),
              AbsorbPointer(
                absorbing: !_hydrated,
                child: _PainSlider(
                  value: _painLevel,
                  onChanged: (v) => setState(() => _painLevel = v),
                ),
              ),
              const SizedBox(height: Insets.lg),
              _SectionHeader(label: 'Symptoms'),
              const SizedBox(height: Insets.xs),
              Text(
                'Tap once for mild, again for moderate or strong, again to '
                'clear.',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: Insets.sm),
              if (_symptomsFailed)
                Text(
                  'Symptoms couldn\'t be loaded, so they are left as they are.',
                  style: theme.textTheme.bodySmall,
                ),
              AbsorbPointer(
                absorbing: !_symptomsLoaded,
                child: Wrap(
                  spacing: Insets.sm,
                  runSpacing: Insets.xs,
                  children: [
                    for (final k in SymptomKind.all)
                      FilterChip(
                        label: Text(
                          _symptoms.containsKey(k.id)
                              ? '${k.label} · ${SymptomKind.severityLabel(_symptoms[k.id]!)}'
                              : k.label,
                        ),
                        selected: _symptoms.containsKey(k.id),
                        onSelected: (_) {
                          Haptics.selection(context);
                          setState(() {
                            final cur = _symptoms[k.id];
                            if (cur == null) {
                              _symptoms[k.id] = 1;
                            } else if (cur < 3) {
                              _symptoms[k.id] = cur + 1;
                            } else {
                              _symptoms.remove(k.id);
                            }
                          });
                        },
                      ),
                  ],
                ),
              ),
              const SizedBox(height: Insets.lg),
              _SectionHeader(label: 'Note'),
              const SizedBox(height: Insets.sm),
              TextField(
                controller: _noteCtrl,
                enabled: _hydrated,
                maxLength: 280,
                maxLines: 3,
                minLines: 2,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'Anything worth remembering?',
                ),
              ),
              const SizedBox(height: Insets.lg),
              FilledButton(
                onPressed: _saving || !_hydrated || !_symptomsLoaded
                    ? null
                    : _save,
                child: _saving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation(Colors.white),
                        ),
                      )
                    : const Text('Save'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.label, this.trailing});

  final String label;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Text(
          label.toUpperCase(),
          style: theme.textTheme.labelSmall?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const Spacer(),
        ?trailing,
      ],
    );
  }
}

class _FlowChips extends StatelessWidget {
  const _FlowChips({required this.selected, required this.onChanged});

  final FlowLevel? selected;

  /// Tapping the selected level again clears it (flow not recorded).
  final ValueChanged<FlowLevel?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: Insets.sm,
      runSpacing: Insets.sm,
      children: [
        for (final level in FlowLevel.values)
          _FlowChip(
            level: level,
            isSelected: selected == level,
            onTap: () => onChanged(selected == level ? null : level),
          ),
      ],
    );
  }
}

class _FlowChip extends StatelessWidget {
  const _FlowChip({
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
        label: 'Flow ${level.label}',
        child: Material(
          color: level.flowBackground,
          borderRadius: BorderRadius.circular(Radii.pill),
          child: InkWell(
            borderRadius: BorderRadius.circular(Radii.pill),
            onTap: onTap,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Radii.pill),
                border: isSelected
                    ? Border.all(color: theme.colorScheme.primary, width: 2)
                    : null,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: Insets.lg,
                vertical: Insets.sm,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.water_drop_rounded,
                    size: 16,
                    color: level.flowForeground,
                  ),
                  const SizedBox(width: Insets.sm),
                  Text(
                    level.label,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: level.flowForeground,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  AnimatedSize(
                    duration: Motion.fast,
                    curve: Motion.gentle,
                    child: isSelected
                        ? Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: Icon(
                              Icons.check_rounded,
                              size: 16,
                              color: level.flowForeground,
                            ),
                          )
                        : const SizedBox.shrink(),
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

class _PainSlider extends StatelessWidget {
  const _PainSlider({required this.value, required this.onChanged});

  final int? value;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final v = (value ?? 0).clamp(0, 10).toDouble();
    final isSet = value != null;

    return Column(
      children: [
        Slider(
          value: v,
          min: 0,
          max: 10,
          divisions: 10,
          label: isSet ? '${value!}' : 'Not set',
          semanticFormatterCallback: (n) =>
              n.round() == 0 ? 'Pain not set' : 'Pain ${n.round()} of 10',
          onChanged: (n) {
            Haptics.selection(context);
            final rounded = n.round();
            onChanged(rounded == 0 ? null : rounded);
          },
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Insets.sm),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'None',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              Text(
                'Severe',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
