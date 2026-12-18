import 'dart:convert';

import '../../data/local_db/date_utils_local.dart';
import '../../data/models/app_settings.dart';
import '../../data/models/cycle_day_log.dart';
import '../../data/models/flow_level.dart';
import '../../data/models/symptom_log.dart';
import 'backup_codec.dart';

/// Everything a person has recorded, in a portable form. This is the JSON
/// export and the plaintext inside a `.flowsafe` backup. It never contains
/// the device database key or anything derived from it.
class DataSnapshot {
  const DataSnapshot({
    required this.exportedAt,
    required this.settings,
    required this.dayLogs,
    required this.symptomLogs,
  });

  static const format = 'flowsafe-data';
  static const version = 1;

  /// Upper bounds that a real history never reaches; anything larger is
  /// treated as a corrupt or hostile file.
  static const maxDayLogs = 100000;
  static const maxNoteLength = 10000;
  static const maxIdLength = 100;

  final DateTime exportedAt;
  final AppSettings settings;
  final List<CycleDayLog> dayLogs;
  final List<SymptomLog> symptomLogs;

  bool get isEmpty => dayLogs.isEmpty && symptomLogs.isEmpty;

  DateTime? get firstDay => dayLogs.isEmpty ? null : dayLogs.first.date;
  DateTime? get lastDay => dayLogs.isEmpty ? null : dayLogs.last.date;

  Map<String, Object?> toJson() => {
    'format': format,
    'version': version,
    'exportedAt': exportedAt.toUtc().toIso8601String(),
    'settings': {
      'notificationPrivacyMode': settings.notificationPrivacyMode.name,
      'onboardingCompleted': settings.onboardingCompleted,
    },
    'dayLogs': [
      for (final l in dayLogs)
        {
          'id': l.id,
          'date': DateUtilsLocal.toIsoDate(l.date),
          'flow': l.flowLevel?.value,
          'pain': l.painLevel,
          'note': l.note,
          'createdAt': l.createdAt.toUtc().toIso8601String(),
          'updatedAt': l.updatedAt.toUtc().toIso8601String(),
        },
    ],
    'symptomLogs': [
      for (final s in symptomLogs)
        {
          'id': s.id,
          'date': DateUtilsLocal.toIsoDate(s.date),
          'symptomId': s.symptomId,
          'severity': s.severity,
          'note': s.note,
        },
    ],
  };

  List<int> toJsonBytes({bool pretty = false}) => utf8.encode(
    pretty
        ? const JsonEncoder.withIndent('  ').convert(toJson())
        : jsonEncode(toJson()),
  );

  /// Parses and fully validates a payload. Throws
  /// [BackupException] (`invalidContent`) on anything unexpected, so a bad
  /// file can never partially change the device.
  static DataSnapshot fromJsonBytes(List<int> bytes) {
    final Object? root;
    try {
      root = jsonDecode(utf8.decode(bytes));
    } on FormatException {
      throw _invalid('not JSON');
    }
    if (root is! Map<String, dynamic>) throw _invalid('root');
    if (root['format'] != format) throw _invalid('format');
    final v = root['version'];
    if (v is! int) throw _invalid('version');
    if (v > version) {
      throw const BackupException(BackupErrorKind.newerVersion, 'payload');
    }

    final settingsJson = root['settings'];
    if (settingsJson is! Map<String, dynamic>) throw _invalid('settings');
    final mode = NotificationPrivacyMode.values.where(
      (m) => m.name == settingsJson['notificationPrivacyMode'],
    );
    final onboarding = settingsJson['onboardingCompleted'];
    if (mode.isEmpty || onboarding is! bool) throw _invalid('settings values');

    final daysJson = root['dayLogs'];
    final symptomsJson = root['symptomLogs'];
    if (daysJson is! List || symptomsJson is! List) throw _invalid('lists');
    if (daysJson.length > maxDayLogs || symptomsJson.length > maxDayLogs * 20) {
      throw _invalid('too many records');
    }

    final ids = <String>{};
    final dates = <String>{};
    final days = <CycleDayLog>[];
    for (final e in daysJson) {
      if (e is! Map<String, dynamic>) throw _invalid('day entry');
      final id = _id(e['id']);
      final dateText = _string(e['date']);
      if (!ids.add(id)) throw _invalid('duplicate id');
      if (!dates.add(dateText)) throw _invalid('duplicate date');
      final flowText = e['flow'];
      FlowLevel? flow;
      if (flowText != null) {
        flow = FlowLevel.tryFromValue(_string(flowText));
        if (flow == null) throw _invalid('flow');
      }
      final pain = e['pain'];
      if (pain != null && (pain is! int || pain < 1 || pain > 10)) {
        throw _invalid('pain');
      }
      days.add(
        CycleDayLog(
          id: id,
          date: _date(dateText),
          flowLevel: flow,
          painLevel: pain as int?,
          note: _note(e['note']),
          createdAt: _instant(e['createdAt']),
          updatedAt: _instant(e['updatedAt']),
        ),
      );
    }
    days.sort((a, b) => a.date.compareTo(b.date));

    final symptomIds = <String>{};
    final symptoms = <SymptomLog>[];
    for (final e in symptomsJson) {
      if (e is! Map<String, dynamic>) throw _invalid('symptom entry');
      final id = _id(e['id']);
      if (!symptomIds.add(id)) throw _invalid('duplicate symptom id');
      final severity = e['severity'];
      if (severity is! int || severity < 0 || severity > 10) {
        throw _invalid('severity');
      }
      symptoms.add(
        SymptomLog(
          id: id,
          date: _date(_string(e['date'])),
          symptomId: _id(e['symptomId']),
          severity: severity,
          note: _note(e['note']),
        ),
      );
    }

    return DataSnapshot(
      exportedAt: _instant(root['exportedAt']),
      settings: AppSettings(
        notificationPrivacyMode: mode.first,
        onboardingCompleted: onboarding,
      ),
      dayLogs: days,
      symptomLogs: symptoms,
    );
  }

  static BackupException _invalid(String what) =>
      BackupException(BackupErrorKind.invalidContent, what);

  static String _string(Object? v) {
    if (v is! String) throw _invalid('expected text');
    return v;
  }

  static String _id(Object? v) {
    final s = _string(v);
    if (s.isEmpty || s.length > maxIdLength) throw _invalid('id');
    return s;
  }

  static String? _note(Object? v) {
    if (v == null) return null;
    final s = _string(v);
    if (s.length > maxNoteLength) throw _invalid('note too long');
    return s;
  }

  static DateTime _date(String s) {
    try {
      return DateUtilsLocal.fromIsoDate(s);
    } on FormatException {
      throw _invalid('date');
    }
  }

  static DateTime _instant(Object? v) {
    final parsed = DateTime.tryParse(_string(v));
    if (parsed == null) throw _invalid('timestamp');
    return parsed.toLocal();
  }
}
