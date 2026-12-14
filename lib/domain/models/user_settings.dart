import 'package:flutter/material.dart';

import 'source.dart';

const String kDefaultNotificationSoundId = 'dipnot_chime_warm';
const String kDefaultAlarmSoundId = 'dipnot_alarm_sunrise';

@immutable
class UserSettings {
  const UserSettings({
    this.dailyReviewTime = '09:00',
    this.dailyCardLimit = 5,
    this.dayStartHour = 0,
    this.themeMode = ThemeMode.system,
    this.lastUsedSourceId = kGeneralSourceId,
    this.analyticsConsent = false,
    this.notificationSoundId = kDefaultNotificationSoundId,
    this.alarmSoundId = kDefaultAlarmSoundId,
    this.notificationPermissionAskedCount = 0,
    this.notificationDeniedBannerDismissed = false,
    this.exactAlarmEnabled = false,
  });

  final String dailyReviewTime;
  final int dailyCardLimit;
  final int dayStartHour;
  final ThemeMode themeMode;
  final String lastUsedSourceId;
  final bool analyticsConsent;
  final String notificationSoundId;
  final String alarmSoundId;
  final int notificationPermissionAskedCount;
  final bool notificationDeniedBannerDismissed;
  final bool exactAlarmEnabled;

  UserSettings copyWith({
    String? dailyReviewTime,
    int? dailyCardLimit,
    int? dayStartHour,
    ThemeMode? themeMode,
    String? lastUsedSourceId,
    bool? analyticsConsent,
    String? notificationSoundId,
    String? alarmSoundId,
    int? notificationPermissionAskedCount,
    bool? notificationDeniedBannerDismissed,
    bool? exactAlarmEnabled,
  }) {
    return UserSettings(
      dailyReviewTime: dailyReviewTime ?? this.dailyReviewTime,
      dailyCardLimit: dailyCardLimit ?? this.dailyCardLimit,
      dayStartHour: dayStartHour ?? this.dayStartHour,
      themeMode: themeMode ?? this.themeMode,
      lastUsedSourceId: lastUsedSourceId ?? this.lastUsedSourceId,
      analyticsConsent: analyticsConsent ?? this.analyticsConsent,
      notificationSoundId: notificationSoundId ?? this.notificationSoundId,
      alarmSoundId: alarmSoundId ?? this.alarmSoundId,
      notificationPermissionAskedCount: notificationPermissionAskedCount ??
          this.notificationPermissionAskedCount,
      notificationDeniedBannerDismissed: notificationDeniedBannerDismissed ??
          this.notificationDeniedBannerDismissed,
      exactAlarmEnabled: exactAlarmEnabled ?? this.exactAlarmEnabled,
    );
  }

  Map<String, dynamic> toJson() => {
        'dailyReviewTime': dailyReviewTime,
        'dailyCardLimit': dailyCardLimit,
        'dayStartHour': dayStartHour,
        'themeMode': themeMode.name,
        'lastUsedSourceId': lastUsedSourceId,
        'analyticsConsent': analyticsConsent,
        'notificationSoundId': notificationSoundId,
        'alarmSoundId': alarmSoundId,
        'notificationPermissionAskedCount': notificationPermissionAskedCount,
        'notificationDeniedBannerDismissed': notificationDeniedBannerDismissed,
        'exactAlarmEnabled': exactAlarmEnabled,
      };

  factory UserSettings.fromJson(Map<String, dynamic> json) {
    final modeName = json['themeMode'] as String? ?? 'system';
    final themeMode = ThemeMode.values.firstWhere(
      (m) => m.name == modeName,
      orElse: () => ThemeMode.system,
    );
    return UserSettings(
      dailyReviewTime: json['dailyReviewTime'] as String? ?? '09:00',
      dailyCardLimit: (json['dailyCardLimit'] as num?)?.toInt() ?? 5,
      dayStartHour: (json['dayStartHour'] as num?)?.toInt() ?? 0,
      themeMode: themeMode,
      lastUsedSourceId: json['lastUsedSourceId'] as String? ?? kGeneralSourceId,
      analyticsConsent: json['analyticsConsent'] as bool? ?? false,
      notificationSoundId:
          json['notificationSoundId'] as String? ?? kDefaultNotificationSoundId,
      alarmSoundId: json['alarmSoundId'] as String? ?? kDefaultAlarmSoundId,
      notificationPermissionAskedCount:
          (json['notificationPermissionAskedCount'] as num?)?.toInt() ?? 0,
      notificationDeniedBannerDismissed:
          json['notificationDeniedBannerDismissed'] as bool? ?? false,
      exactAlarmEnabled: json['exactAlarmEnabled'] as bool? ?? false,
    );
  }
}
