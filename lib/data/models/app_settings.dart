class AppSettings {
  const AppSettings({
    this.appLockEnabled = false,
    this.privateSessionModeEnabled = false,
    this.localBackupEnabled = false,
    this.simpleModeEnabled = true,
    this.fertilityFeaturesEnabled = false,
    this.notificationPrivacyMode = NotificationPrivacyMode.private,
    this.onboardingCompleted = false,
  });

  final bool appLockEnabled;
  final bool privateSessionModeEnabled;
  final bool localBackupEnabled;
  final bool simpleModeEnabled;
  final bool fertilityFeaturesEnabled;
  final NotificationPrivacyMode notificationPrivacyMode;
  final bool onboardingCompleted;

  AppSettings copyWith({
    bool? appLockEnabled,
    bool? privateSessionModeEnabled,
    bool? localBackupEnabled,
    bool? simpleModeEnabled,
    bool? fertilityFeaturesEnabled,
    NotificationPrivacyMode? notificationPrivacyMode,
    bool? onboardingCompleted,
  }) {
    return AppSettings(
      appLockEnabled: appLockEnabled ?? this.appLockEnabled,
      privateSessionModeEnabled:
          privateSessionModeEnabled ?? this.privateSessionModeEnabled,
      localBackupEnabled: localBackupEnabled ?? this.localBackupEnabled,
      simpleModeEnabled: simpleModeEnabled ?? this.simpleModeEnabled,
      fertilityFeaturesEnabled:
          fertilityFeaturesEnabled ?? this.fertilityFeaturesEnabled,
      notificationPrivacyMode:
          notificationPrivacyMode ?? this.notificationPrivacyMode,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
    );
  }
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
