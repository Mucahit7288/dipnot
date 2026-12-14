import 'package:flutter/material.dart';

import 'source.dart';

@immutable
class UserSettings {
  const UserSettings({
    this.dailyReviewTime = '09:00',
    this.dailyCardLimit = 5,
    this.dayStartHour = 0,
    this.themeMode = ThemeMode.system,
    this.lastUsedSourceId = kGeneralSourceId,
    this.analyticsConsent = false,
  });

  final String dailyReviewTime;
  final int dailyCardLimit;
  final int dayStartHour;
  final ThemeMode themeMode;
  final String lastUsedSourceId;
  final bool analyticsConsent;

  UserSettings copyWith({
    String? dailyReviewTime,
    int? dailyCardLimit,
    int? dayStartHour,
    ThemeMode? themeMode,
    String? lastUsedSourceId,
    bool? analyticsConsent,
  }) {
    return UserSettings(
      dailyReviewTime: dailyReviewTime ?? this.dailyReviewTime,
      dailyCardLimit: dailyCardLimit ?? this.dailyCardLimit,
      dayStartHour: dayStartHour ?? this.dayStartHour,
      themeMode: themeMode ?? this.themeMode,
      lastUsedSourceId: lastUsedSourceId ?? this.lastUsedSourceId,
      analyticsConsent: analyticsConsent ?? this.analyticsConsent,
    );
  }
}
