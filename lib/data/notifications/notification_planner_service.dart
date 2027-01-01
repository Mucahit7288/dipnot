import 'dart:io';
import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../core/audio/sound_catalog.dart';
import '../../domain/services/notification_plan_builder.dart';
import '../in_memory/in_memory_store.dart';

class NotificationStatus {
  const NotificationStatus({
    required this.notificationsGranted,
    required this.exactAlarmGranted,
    required this.permanentlyDenied,
  });

  final bool notificationsGranted;
  final bool exactAlarmGranted;
  final bool permanentlyDenied;
}

/// Platform adapter around [FlutterLocalNotificationsPlugin] executing the
/// deterministic plan built by [buildNotificationPlan].
class NotificationPlannerService {
  NotificationPlannerService({
    FlutterLocalNotificationsPlugin? plugin,
    this.onPayloadTap,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const String _androidNotificationIcon = 'ic_stat_dipnot';
  static const Color _androidNotificationColor = Color(0xFF9E4728);

  final FlutterLocalNotificationsPlugin _plugin;
  void Function(String payload)? onPayloadTap;

  bool _initialized = false;
  bool _notificationsGranted = false;
  bool _exactAlarmGranted = false;
  int _lastHabitSlotCount = 0;

  bool get notificationsGranted => _notificationsGranted;
  bool get exactAlarmGranted => _exactAlarmGranted;
  int get lastHabitSlotCount => _lastHabitSlotCount;

  bool get _isMobilePlatform =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  Future<void> initialize() async {
    if (_initialized || !_isMobilePlatform) {
      _initialized = true;
      return;
    }

    try {
      tzdata.initializeTimeZones();
      final tzInfo = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(tzInfo.identifier));

      const androidInit = AndroidInitializationSettings(_androidNotificationIcon);
      const darwinInit = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );

      await _plugin.initialize(
        settings: const InitializationSettings(
          android: androidInit,
          iOS: darwinInit,
          macOS: darwinInit,
        ),
        onDidReceiveNotificationResponse: (response) {
          final payload = response.payload;
          if (payload != null && payload.isNotEmpty) {
            onPayloadTap?.call(payload);
          }
        },
      );
      _initialized = true;
    } catch (e) {
      debugPrint('NotificationPlannerService init skipped: $e');
    }
  }

  Future<NotificationStatus> refreshPermissions() async {
    if (!_isMobilePlatform) {
      return const NotificationStatus(
        notificationsGranted: false,
        exactAlarmGranted: false,
        permanentlyDenied: false,
      );
    }

    try {
      final notifStatus = await Permission.notification.status;
      _notificationsGranted = notifStatus.isGranted;

      var exactGranted = true;
      if (Platform.isAndroid) {
        final exactStatus = await Permission.scheduleExactAlarm.status;
        exactGranted = exactStatus.isGranted;
      }
      _exactAlarmGranted = exactGranted;

      return NotificationStatus(
        notificationsGranted: _notificationsGranted,
        exactAlarmGranted: _exactAlarmGranted,
        permanentlyDenied: notifStatus.isPermanentlyDenied,
      );
    } catch (e) {
      debugPrint('Permission status check ignored: $e');
      return const NotificationStatus(
        notificationsGranted: false,
        exactAlarmGranted: false,
        permanentlyDenied: false,
      );
    }
  }

  Future<bool> requestNotificationPermission() async {
    if (!_isMobilePlatform) return false;
    try {
      final status = await Permission.notification.request();
      _notificationsGranted = status.isGranted;
      return _notificationsGranted;
    } catch (e) {
      debugPrint('Permission request ignored: $e');
      return false;
    }
  }

  Future<bool> requestExactAlarmPermission() async {
    if (!Platform.isAndroid) return true;
    try {
      final status = await Permission.scheduleExactAlarm.request();
      _exactAlarmGranted = status.isGranted;
      return _exactAlarmGranted;
    } catch (e) {
      debugPrint('Exact alarm permission ignored: $e');
      return false;
    }
  }

  Future<void> openSystemNotificationSettings() async {
    try {
      await openAppSettings();
    } catch (e) {
      debugPrint('openAppSettings ignored: $e');
    }
  }

  /// Idempotently synchronizes OS scheduled notifications with [store].
  Future<NotificationPlan> replan(InMemoryStore store) async {
    await initialize();
    await refreshPermissions();

    final plan = buildNotificationPlan(
      notificationsGranted: _notificationsGranted,
      nowLocal: store.now(),
      settings: store.settings,
      activeNotes: store.activeNotes(),
      activeTasks: store.allActiveTasks(),
    );
    _lastHabitSlotCount = plan.habitSlotCount;

    if (!_isMobilePlatform) {
      return plan;
    }

    try {
      await _plugin.cancelAll();
      if (!_notificationsGranted) {
        return plan;
      }

      final notifSound =
          SoundCatalog.notificationById(store.settings.notificationSoundId);
      final alarmSound =
          SoundCatalog.alarmById(store.settings.alarmSoundId);
      final scheduleMode =
          (store.settings.exactAlarmEnabled && _exactAlarmGranted)
              ? AndroidScheduleMode.exactAllowWhileIdle
              : AndroidScheduleMode.inexactAllowWhileIdle;

      for (final entry in plan.entries) {
        final sound = entry.isAlarm ? alarmSound : notifSound;
        final channelPrefix = switch (entry.kind) {
          ScheduledNotificationKind.dailySummary => 'dipnot_summary',
          ScheduledNotificationKind.habitDaily ||
          ScheduledNotificationKind.habitWeekly =>
            entry.isAlarm ? 'dipnot_alarm' : 'dipnot_habit',
          ScheduledNotificationKind.oneOffTask =>
            entry.isAlarm ? 'dipnot_alarm' : 'dipnot_task',
        };
        final channelId = '${channelPrefix}_${sound.id}';
        final channelName = entry.isAlarm
            ? 'Dipnot Tam Ekran Alarmlar (${sound.title})'
            : 'Dipnot Hatırlatıcılar (${sound.title})';

        final details = NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            channelName,
            channelDescription: 'Dipnot tekrar ve alışkanlık bildirimleri',
            icon: _androidNotificationIcon,
            color: _androidNotificationColor,
            importance: entry.isAlarm ? Importance.max : Importance.high,
            priority: entry.isAlarm ? Priority.max : Priority.high,
            sound: RawResourceAndroidNotificationSound(sound.androidRawResource),
            playSound: true,
            fullScreenIntent: entry.isAlarm,
            category: entry.isAlarm
                ? AndroidNotificationCategory.alarm
                : AndroidNotificationCategory.reminder,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
            sound: '${sound.id}.wav',
          ),
        );

        final tzWhen = tz.TZDateTime.from(entry.scheduledLocal, tz.local);
        final matchComponents = switch (entry.repeatPattern) {
          NotificationRepeatPattern.none => null,
          NotificationRepeatPattern.time => DateTimeComponents.time,
          NotificationRepeatPattern.dayOfWeekAndTime =>
            DateTimeComponents.dayOfWeekAndTime,
        };

        await _plugin.zonedSchedule(
          id: entry.id,
          scheduledDate: tzWhen,
          notificationDetails: details,
          androidScheduleMode: scheduleMode,
          title: entry.title,
          body: entry.body,
          payload: entry.payload,
          matchDateTimeComponents: matchComponents,
        );
      }
    } catch (e) {
      debugPrint('Notification replan error: $e');
    }

    return plan;
  }

  /// Sends an immediate local notification using the selected custom sound.
  Future<void> sendTestNotification({required String soundId}) async {
    await initialize();
    if (!_isMobilePlatform) return;
    final sound = SoundCatalog.notificationById(soundId);
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        'dipnot_test_${sound.id}',
        'Dipnot Test (${sound.title})',
        icon: _androidNotificationIcon,
        color: _androidNotificationColor,
        importance: Importance.high,
        priority: Priority.high,
        sound: RawResourceAndroidNotificationSound(sound.androidRawResource),
        playSound: true,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentSound: true,
        sound: '${sound.id}.wav',
      ),
    );

    await _plugin.show(
      id: 99999,
      title: 'Dipnot · Örnek Bildirim',
      body: 'Seçili ses: ${sound.title}. Bugün notlarına göz atmaya hazır mısın?',
      notificationDetails: details,
      payload: 'today',
    );
  }

  /// Schedules a snooze alarm notification [minutes] from now.
  Future<void> scheduleSnoozeAlarm({
    required String taskId,
    required String title,
    required String quotePreview,
    required String alarmSoundId,
    int minutes = 5,
  }) async {
    await initialize();
    if (!_isMobilePlatform) return;
    final sound = SoundCatalog.alarmById(alarmSoundId);
    final when = tz.TZDateTime.now(tz.local).add(Duration(minutes: minutes));
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        'dipnot_alarm_${sound.id}',
        'Dipnot Tam Ekran Alarmlar (${sound.title})',
        icon: _androidNotificationIcon,
        color: _androidNotificationColor,
        importance: Importance.max,
        priority: Priority.max,
        sound: RawResourceAndroidNotificationSound(sound.androidRawResource),
        playSound: true,
        fullScreenIntent: true,
        category: AndroidNotificationCategory.alarm,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentSound: true,
        sound: '${sound.id}.wav',
      ),
    );
    await _plugin.zonedSchedule(
      id: 80000 + (taskId.hashCode.abs() % 10000),
      scheduledDate: when,
      notificationDetails: details,
      androidScheduleMode: _exactAlarmGranted
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      title: 'Erteleme: $title',
      body: quotePreview.isNotEmpty
          ? quotePreview
          : 'Ertelediğin Dipnot alarmı çalıyor.',
      payload: 'alarm:$taskId',
    );
  }

  Future<void> cancelAll() async {
    if (!_isMobilePlatform) return;
    try {
      await _plugin.cancelAll();
    } catch (_) {}
  }
}
