import 'package:flow_safe/services/notifications/reminder_service.dart';
import 'package:flutter/material.dart' show TimeOfDay;

/// Stands in for the phone's notification system in widget tests.
class FakeReminderService implements ReminderService {
  TimeOfDay? time;
  int disabledCount = 0;

  @override
  Future<TimeOfDay?> current() async => time;

  @override
  Future<ReminderResult> enable(TimeOfDay t) async {
    time = t;
    return ReminderResult.enabled;
  }

  @override
  Future<void> refresh() async {}

  @override
  Future<void> disable() async {
    time = null;
    disabledCount++;
  }
}
