import '../../data/models/crash_report.dart';

class ManualCrashReportService {
  CrashReport generateSampleReport() {
    return CrashReport(
      errorCode: 'SAMPLE-001',
      appVersion: '0.1.0',
      platform: 'unknown',
      osVersion: 'unknown',
      createdAt: DateTime.now(),
    );
  }
}
