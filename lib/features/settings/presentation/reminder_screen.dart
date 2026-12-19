import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/flow_safe_tokens.dart';
import '../../../app/providers.dart';
import '../../../services/notifications/reminder_service.dart';
import '../../../widgets/flow_safe_app_bar.dart';
import '../../../widgets/flow_safe_section_card.dart';

/// Optional daily check-in reminder. Off by default; permission is asked only
/// when it is switched on.
class ReminderScreen extends ConsumerStatefulWidget {
  const ReminderScreen({super.key});

  @override
  ConsumerState<ReminderScreen> createState() => _ReminderScreenState();
}

class _ReminderScreenState extends ConsumerState<ReminderScreen> {
  TimeOfDay? _time;
  bool _loaded = false;
  bool _busy = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final t = await ref.read(reminderServiceProvider).current();
    if (mounted) {
      setState(() {
        _time = t;
        _loaded = true;
      });
    }
  }

  Future<void> _set(TimeOfDay time) async {
    setState(() {
      _busy = true;
      _message = null;
    });
    final result = await ref.read(reminderServiceProvider).enable(time);
    if (!mounted) return;
    setState(() {
      _busy = false;
      switch (result) {
        case ReminderResult.enabled:
          _time = time;
        case ReminderResult.permissionDenied:
          _message =
              'Notifications are blocked for FlowSafe. You can allow them in '
              'your phone\'s settings. Tracking works the same without them.';
        case ReminderResult.failed:
          _message = 'The reminder could not be set. Nothing was changed.';
      }
    });
  }

  Future<void> _toggle(bool on) async {
    if (!on) {
      setState(() => _busy = true);
      await ref.read(reminderServiceProvider).disable();
      if (mounted) {
        setState(() {
          _time = null;
          _busy = false;
          _message = null;
        });
      }
      return;
    }
    await _set(const TimeOfDay(hour: 20, minute: 0));
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time ?? const TimeOfDay(hour: 20, minute: 0),
    );
    if (picked != null) await _set(picked);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final on = _time != null;
    return Scaffold(
      appBar: const FlowSafeAppBar(title: 'Daily reminder'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          Insets.xl,
          Insets.sm,
          Insets.xl,
          Insets.xxl,
        ),
        children: [
          Text(
            'A gentle prompt once a day to check in. It is scheduled by your '
            'phone, works offline, and nothing is sent anywhere.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: Insets.lg),
          if (!_loaded)
            const Center(child: CircularProgressIndicator())
          else ...[
            FlowSafeSectionCard(
              tone: FlowSafeSectionTone.white,
              child: Material(
                color: Colors.transparent,
                child: Column(
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Daily check-in'),
                      subtitle: Text(on ? 'On.' : 'Off unless you turn it on.'),
                      value: on,
                      onChanged: _busy ? null : _toggle,
                    ),
                    if (on)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Time'),
                        subtitle: Text(_time!.format(context)),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: _busy ? null : _pickTime,
                      ),
                  ],
                ),
              ),
            ),
            if (_message != null) ...[
              const SizedBox(height: Insets.md),
              Text(_message!, style: theme.textTheme.bodyMedium),
            ],
            const SizedBox(height: Insets.lg),
            FlowSafeSectionCard(
              tone: FlowSafeSectionTone.lavender,
              child: Text(
                'What it will say: "FlowSafe: A quiet moment to check in." It '
                'never mentions periods, dates or estimates, and Android hides it '
                'on the lock screen (iPhone may not). Your phone still shows the app name, and the '
                'time you pick could hint that you use a tracker. Opening '
                'FlowSafe still asks for your PIN if you set one.',
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
