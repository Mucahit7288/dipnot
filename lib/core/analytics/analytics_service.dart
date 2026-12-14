import 'package:flutter/foundation.dart';

import '../../domain/models/note.dart';
import '../../domain/models/task.dart';
import '../../domain/models/user_settings.dart';
import '../../domain/services/leitner_engine.dart';

typedef AnalyticsEventSink = void Function(
  String name,
  Map<String, Object> parameters,
);

/// Privacy-preserving, strictly opt-in analytics logger per PRD v1.4 §8.3 & §11.3.
///
/// Never emits events unless `settings.analyticsConsent == true`, and never
/// includes note content, source titles, or personal reflections.
class AnalyticsService {
  AnalyticsService({
    required UserSettings Function() settingsReader,
    this.sink,
  }) : _readSettings = settingsReader;

  final UserSettings Function() _readSettings;
  final AnalyticsEventSink? sink;

  final List<({String name, Map<String, Object> params})> recordedEvents = [];

  bool get isEnabled => _readSettings().analyticsConsent;

  void logNoteCaptured({
    required CaptureMethod mode,
    required int durationMs,
  }) {
    _emit('note_captured', {
      'mode': mode.name,
      'duration_ms': durationMs,
    });
  }

  void logCardReviewed({
    required ReviewResult result,
    required int boxLevel,
    required bool isPinned,
  }) {
    _emit('card_reviewed', {
      'result': result.name,
      'box_level': boxLevel,
      'is_pinned': isPinned,
    });
  }

  void logNoteToTaskConverted({required RepeatType repeatType}) {
    _emit('note_to_task_converted', {
      'repeat_type': repeatType.name,
    });
  }

  void logDailyReminderOpened({required int dayOffset}) {
    _emit('daily_reminder_opened', {
      'day_offset': dayOffset.clamp(0, 6),
    });
  }

  void logNotificationPermissionResult({
    required bool granted,
    required String surface,
  }) {
    _emit('notification_permission_result', {
      'granted': granted,
      'surface': surface,
    });
  }

  void _emit(String name, Map<String, Object> params) {
    if (!isEnabled) return;
    final clean = Map<String, Object>.unmodifiable(params);
    recordedEvents.add((name: name, params: clean));
    if (sink != null) {
      sink!(name, clean);
    } else {
      debugPrint('Analytics [opt-in] $name: $clean');
    }
  }
}
