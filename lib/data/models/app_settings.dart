class AppSettings {
  const AppSettings({
    this.notificationPrivacyMode = NotificationPrivacyMode.private,
    this.onboardingCompleted = false,
  });

  final NotificationPrivacyMode notificationPrivacyMode;
  final bool onboardingCompleted;

  AppSettings copyWith({
    NotificationPrivacyMode? notificationPrivacyMode,
    bool? onboardingCompleted,
  }) {
    return AppSettings(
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
