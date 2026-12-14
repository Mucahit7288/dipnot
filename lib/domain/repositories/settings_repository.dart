import 'package:flutter/material.dart';

import '../models/user_settings.dart';

abstract interface class SettingsRepository {
  UserSettings getSettings();
  void updateThemeMode(ThemeMode mode);
  void updateDailyCardLimit(int limit);
  void updateDayStartHour(int hour);
  void updateDailyReviewTime(String time);
  void updateLastUsedSourceId(String sourceId);
  void updateAnalyticsConsent(bool consent);
  void updateNotificationSoundId(String soundId);
  void updateAlarmSoundId(String soundId);
  void incrementNotificationPermissionAskedCount();
  void updateNotificationDeniedBannerDismissed(bool dismissed);
  void updateExactAlarmEnabled(bool enabled);
}
