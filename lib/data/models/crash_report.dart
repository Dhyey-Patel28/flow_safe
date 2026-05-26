class CrashReport {
  const CrashReport({
    required this.errorCode,
    required this.appVersion,
    required this.platform,
    required this.osVersion,
    required this.createdAt,
  });

  final String errorCode;
  final String appVersion;
  final String platform;
  final String osVersion;
  final DateTime createdAt;

  String toSanitizedText() {
    return '''
Crash Report

Error code: $errorCode
App version: $appVersion
Platform: $platform
OS version: $osVersion
Created at: $createdAt

Not included:
- Period logs
- Symptoms
- Notes
- Export files
- Personal identifiers
''';
  }
}
