class AppSettings {
  const AppSettings({
    this.appLockEnabled = false,
    this.privateSessionModeEnabled = false,
    this.localBackupEnabled = false,
    this.simpleModeEnabled = true,
    this.fertilityFeaturesEnabled = false,
    this.notificationPrivacyMode = NotificationPrivacyMode.private,
  });

  final bool appLockEnabled;
  final bool privateSessionModeEnabled;
  final bool localBackupEnabled;
  final bool simpleModeEnabled;
  final bool fertilityFeaturesEnabled;
  final NotificationPrivacyMode notificationPrivacyMode;
}

enum NotificationPrivacyMode {
  private,
  helpful,
  custom;

  String get label {
    switch (this) {
      case NotificationPrivacyMode.private:
        return 'Private';
      case NotificationPrivacyMode.helpful:
        return 'Helpful';
      case NotificationPrivacyMode.custom:
        return 'Custom';
    }
  }
}