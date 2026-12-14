import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/audio/sound_catalog.dart';
import '../../core/audio/sound_preview_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models/task.dart';
import '../providers/app_providers.dart';

/// V1.1 Full-screen editorial alarm experience showing the linked quote,
/// looping the user's chosen alarm sound, and offering 5/10m snooze or completion.
class AlarmRingingScreen extends ConsumerStatefulWidget {
  const AlarmRingingScreen({
    super.key,
    required this.taskId,
  });

  final String taskId;

  @override
  ConsumerState<AlarmRingingScreen> createState() => _AlarmRingingScreenState();
}

class _AlarmRingingScreenState extends ConsumerState<AlarmRingingScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final SoundPreviewService _soundService;
  Timer? _clockTimer;
  Timer? _hapticTimer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _soundService = ref.read(soundPreviewServiceProvider);
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);

    _clockTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });

    Future.microtask(_startAlarmAudio);
    _hapticTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      HapticFeedback.mediumImpact();
    });
  }

  Future<void> _startAlarmAudio() async {
    if (!mounted) return;
    final settings = ref.read(settingsProvider);
    final sound = SoundCatalog.alarmById(settings.alarmSoundId);
    await _soundService.startAlarmLoop(sound);
  }

  Future<void> _stopAlarmAudio() async {
    _hapticTimer?.cancel();
    _hapticTimer = null;
    await _soundService.stop();
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _hapticTimer?.cancel();
    _pulseController.dispose();
    _soundService.stop();
    super.dispose();
  }

  Future<void> _snooze(int minutes, String title, String preview) async {
    await _stopAlarmAudio();
    final settings = ref.read(settingsProvider);
    await ref.read(notificationPlannerProvider).scheduleSnoozeAlarm(
          taskId: widget.taskId,
          title: title,
          quotePreview: preview,
          alarmSoundId: settings.alarmSoundId,
          minutes: minutes,
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Alarm $minutes dakika ertelendi')),
    );
    _exitScreen();
  }

  Future<void> _completeAndDismiss(Task? task) async {
    if (task != null) {
      final todayKey = ref.read(todayKeyProvider);
      final doneToday = task.isHabit
          ? task.lastCompletedDate == todayKey
          : task.isCompleted;
      if (!doneToday) {
        ref.read(taskRepositoryProvider).toggleTaskCompletion(task.id, todayKey);
      }
    }
    await _stopAlarmAudio();
    if (!mounted) return;
    _exitScreen();
  }

  void _exitScreen() {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      if (router.canPop()) {
        router.pop();
      } else {
        router.go('/today');
      }
      return;
    }
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final dark = DipnotColors.dark;
    final task = widget.taskId == 'preview'
        ? null
        : ref.watch(taskRepositoryProvider).getById(widget.taskId);

    final title = task?.title ?? '21:00\'de 10 sayfa kitap oku';
    final quote = (task != null && task.linkedNotePreview.isNotEmpty)
        ? task.linkedNotePreview
        : 'Atomik Alışkanlıklar: "Yeni bir alışkanlık başlatırken harcanan süre iki dakikayı geçmemelidir; asıl mesele ritüeli oturtmaktır."';
    final clockText = DateFormat('HH:mm', 'tr_TR').format(_now);
    final dateText = DateFormat('d MMMM EEEE', 'tr_TR').format(_now);

    return Scaffold(
      backgroundColor: dark.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  tooltip: 'Sesi kapat ve çık',
                  onPressed: () async {
                    await _stopAlarmAudio();
                    if (mounted) _exitScreen();
                  },
                  icon: Icon(Icons.close, color: dark.textSecondary),
                ),
              ),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedBuilder(
                          animation: _pulseController,
                          builder: (context, child) {
                            final scale =
                                1.0 + (_pulseController.value * 0.16);
                            return Stack(
                              alignment: Alignment.center,
                              children: [
                                Transform.scale(
                                  scale: scale * 1.25,
                                  child: Container(
                                    width: 88,
                                    height: 88,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color:
                                          dark.accent.withValues(alpha: 0.12),
                                    ),
                                  ),
                                ),
                                Transform.scale(
                                  scale: scale,
                                  child: Container(
                                    width: 72,
                                    height: 72,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color:
                                          dark.accent.withValues(alpha: 0.22),
                                    ),
                                  ),
                                ),
                                child!,
                              ],
                            );
                          },
                          child: CircleAvatar(
                            radius: 30,
                            backgroundColor: dark.accent,
                            foregroundColor: dark.onAccent,
                            child: const Icon(Icons.alarm, size: 30),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          clockText,
                          textAlign: TextAlign.center,
                          style: Theme.of(context)
                              .textTheme
                              .displayMedium
                              ?.copyWith(
                                color: dark.textPrimary,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -1.5,
                              ),
                        ),
                        Text(
                          dateText,
                          textAlign: TextAlign.center,
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: dark.textSecondary),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          title,
                          textAlign: TextAlign.center,
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(
                                color: dark.accent,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: dark.cardSurface,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: dark.borderSubtle),
                          ),
                          child: Text(
                            quote,
                            textAlign: TextAlign.center,
                            style: AppTheme.quoteStyle(
                              context,
                              fontSize: 18,
                              height: 1.5,
                              color: dark.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: dark.textPrimary,
                        side: BorderSide(color: dark.borderSubtle),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: () => _snooze(5, title, quote),
                      child: const Text('5 dk Ertele'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: dark.textPrimary,
                        side: BorderSide(color: dark.borderSubtle),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: () => _snooze(10, title, quote),
                      child: const Text('10 dk Ertele'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: dark.success,
                  foregroundColor: dark.onAccent,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                onPressed: () => _completeAndDismiss(task),
                icon: const Icon(Icons.check_circle_outline),
                label: const Text(
                  'Tamamla & Kapat',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
