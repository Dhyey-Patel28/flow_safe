import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// What happened when someone tried to switch reminders on.
enum ReminderResult { enabled, permissionDenied, failed }

/// An optional once-a-day prompt to open FlowSafe. It is scheduled with the
/// phone's own alarm system, so nothing is sent or fetched. The wording is
/// deliberately neutral and never mentions periods, dates or predictions.
///
/// The scheduled notification itself is the stored setting: the chosen time
/// travels in its payload, so there is no second copy to fall out of step.
abstract class ReminderService {
  /// The time of the daily reminder, or null when it is off.
  Future<TimeOfDay?> current();

  Future<ReminderResult> enable(TimeOfDay time);

  /// Re-creates an existing reminder for the phone's current time zone.
  /// Does nothing when the reminder is off. Never asks for permission.
  Future<void> refresh();

  Future<void> disable();
}

class LocalReminderService implements ReminderService {
  LocalReminderService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _ready = false;

  static const _id = 1;
  static const _channel = 'daily_checkin';

  Future<void> _init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    _ready = true;
  }

  Future<void> _syncZone() async {
    final name = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(name.identifier));
  }

  @override
  Future<void> refresh() async {
    try {
      final t = await current();
      if (t != null) await _schedule(t);
    } catch (_) {}
  }

  @override
  Future<TimeOfDay?> current() async {
    try {
      await _init();
      final pending = await _plugin.pendingNotificationRequests();
      for (final n in pending) {
        if (n.id != _id) continue;
        final parts = (n.payload ?? '').split(':');
        if (parts.length != 2) return null;
        final h = int.tryParse(parts[0]);
        final m = int.tryParse(parts[1]);
        if (h == null || m == null) return null;
        return TimeOfDay(hour: h, minute: m);
      }
    } catch (_) {}
    return null;
  }

  @override
  Future<ReminderResult> enable(TimeOfDay time) async {
    try {
      await _init();
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      final granted =
          await android?.requestNotificationsPermission() ??
          await ios?.requestPermissions(alert: true) ??
          false;
      if (!granted) return ReminderResult.permissionDenied;
      await _schedule(time);
      return ReminderResult.enabled;
    } catch (_) {
      return ReminderResult.failed;
    }
  }

  Future<void> _schedule(TimeOfDay time) async {
    await _init();
    await _syncZone();
    final now = tz.TZDateTime.now(tz.local);
    var when = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );
    if (!when.isAfter(now)) {
      // Next calendar day at the same clock time, even across a DST change.
      when = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day + 1,
        time.hour,
        time.minute,
      );
    }
    {
      await _plugin.zonedSchedule(
        id: _id,
        title: 'FlowSafe',
        body: 'A quiet moment to check in.',
        scheduledDate: when,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _channel,
            'Daily check-in',
            channelDescription: 'An optional daily reminder to open FlowSafe.',
            importance: Importance.low,
            priority: Priority.low,
            visibility: NotificationVisibility.secret,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        // Inexact: no special alarm permission, and a few minutes of drift
        // does not matter for a gentle daily prompt.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: '${time.hour}:${time.minute}',
      );
    }
  }

  @override
  Future<void> disable() async {
    try {
      await _init();
      await _plugin.cancelAll();
    } catch (_) {}
  }
}
