import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/audio/sound_catalog.dart';
import '../../core/design/design_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../data/auth/account_deletion_service.dart';
import '../../data/demo/demo_seed.dart';
import '../../domain/models/task.dart';
import '../../domain/services/notification_plan_builder.dart';
import '../../domain/services/task_schedule_engine.dart';
import '../providers/app_providers.dart';
import '../widgets/battery_guide_sheet.dart';
import '../widgets/dipnot_ui_kit.dart';
import '../widgets/export_data_sheet.dart';
import '../widgets/home_widget_preview_card.dart';
import '../widgets/sound_picker_sheet.dart';
import '../widgets/task_detail_sheet.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  int _estimateHabitSlots(List<Task> tasks) {
    var slots = 0;
    for (final t in tasks) {
      if (t.reminderTime == null) continue;
      if (t.repeatType == RepeatType.daily) slots += 1;
      if (t.repeatType == RepeatType.weekly) slots += t.repeatDays.length;
    }
    return slots;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.dipnotColors;
    final settings = ref.watch(settingsProvider);
    final settingsRepo = ref.watch(settingsRepositoryProvider);
    final todayKey = ref.watch(todayKeyProvider);
    final activeTasks = ref.watch(allActiveTasksProvider);
    final scheduledTasks = activeTasks
        .where((t) =>
            (t.isHabit && t.reminderTime != null) ||
            (!t.isHabit && !t.isCompleted && t.reminderAt != null))
        .toList();
    final habitSlots = _estimateHabitSlots(activeTasks);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            DipnotDesignConfig.pageHorizontalPadding,
            0,
            DipnotDesignConfig.pageHorizontalPadding,
            DipnotDesignConfig.listBottomPadding,
          ),
          children: [
            const Padding(
              padding: EdgeInsets.zero,
              child: _InlineSettingsHeader(),
            ),
            const SizedBox(height: 6),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'Yaklaşan Hatırlatıcılar & Alışkanlıklar',
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: palette.secondarySurface,
                            borderRadius: BorderRadius.circular(
                              DipnotDesignConfig.pillRadius,
                            ),
                          ),
                          child: Text(
                            '$habitSlots / 40 alışkanlık slotu',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  color: habitSlots > 40
                                      ? palette.accent
                                      : palette.textSecondary,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (scheduledTasks.isEmpty)
                      Text(
                        'Saatli bir alışkanlık veya görev hatırlatıcısı henüz yok. Bugün veya + üzerinden ekleyebilirsin.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: palette.textSecondary,
                            ),
                      )
                    else
                      ...scheduledTasks.map((task) {
                        final streak = displayStreak(task, todayKey);
                        final leadingTop = task.isHabit
                            ? (task.reminderTime ?? 'Ritim')
                            : DateFormat('HH:mm', 'tr_TR')
                                .format(task.reminderAt!);
                        final leadingBottom = task.isHabit
                            ? (task.repeatType == RepeatType.daily
                                ? 'Her gün'
                                : 'Haftalık')
                            : DateFormat('d MMM', 'tr_TR')
                                .format(task.reminderAt!);
                        return DipnotSplitTaskRow(
                          leadingTop: leadingTop,
                          leadingBottom: leadingBottom,
                          title: task.title,
                          badgeText: streak > 0 ? '$streak gün seri' : null,
                          isAlarm: task.alertLevel == AlertLevel.alarm,
                          trailingWidget: Icon(
                            Icons.chevron_right,
                            color: palette.textSecondary,
                            size: 20,
                          ),
                          onTap: () => showTaskDetailSheet(context, task),
                        );
                      }),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Görünüm',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 12),
                    SegmentedButton<ThemeMode>(
                      segments: const [
                        ButtonSegment(
                          value: ThemeMode.system,
                          label: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('Sistem'),
                          ),
                        ),
                        ButtonSegment(
                          value: ThemeMode.light,
                          label: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('Açık'),
                          ),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          label: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('Koyu'),
                          ),
                        ),
                      ],
                      selected: {settings.themeMode},
                      onSelectionChanged: (modes) {
                        settingsRepo.updateThemeMode(modes.first);
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Aralıklı Tekrar & Gün Ayarları',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Expanded(
                          child: Text('Günlük maksimum kart sayısı'),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: palette.secondarySurface,
                            borderRadius: BorderRadius.circular(
                              DipnotDesignConfig.pillRadius,
                            ),
                          ),
                          child: Text(
                            '${settings.dailyCardLimit} kart',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: palette.accent,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: settings.dailyCardLimit.toDouble(),
                      min: 3,
                      max: 10,
                      divisions: 7,
                      label: '${settings.dailyCardLimit}',
                      onChanged: (value) {
                        settingsRepo.updateDailyCardLimit(value.round());
                      },
                    ),
                    const Divider(height: 20),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Gece Kuşu Modu (gün 04:00\'te başlar)'),
                      subtitle: Text(
                        settings.dayStartHour == 4
                            ? 'Gece 04:00\'ten önceki saatler önceki güne sayılır'
                            : 'Varsayılan: gün gece yarısı 00:00\'da başlar',
                      ),
                      value: settings.dayStartHour == 4,
                      onChanged: (enabled) {
                        settingsRepo.updateDayStartHour(enabled ? 4 : 0);
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            _NotificationSettingsCard(habitSlots: habitSlots),
            const SizedBox(height: 14),
            const HomeWidgetPreviewCard(),
            const SizedBox(height: 14),
            Card(
              child: MergeSemantics(
                child: ListTile(
                  leading: Icon(Icons.cloud_outlined, color: palette.accent),
                  title: const Text('Bulut Hesabı & Senkronizasyon'),
                  subtitle: Consumer(
                    builder: (context, ref, _) {
                      final auth = ref.watch(authSummaryProvider).value;
                      if (auth != null && auth.isSignedIn) {
                        return Text(
                          'Bağlı hesap: ${auth.email ?? auth.uid} · Firestore eur3',
                        );
                      }
                      if (auth != null && auth.isFirebaseConfigured) {
                        return const Text(
                          'Firebase hazır · Cihazlar arası eşitleme için giriş yap',
                        );
                      }
                      return const Text(
                        'Çevrimdışı yerel depo aktif (cihazında kalıcı). Bulut hesabı ekranını aç.',
                      );
                    },
                  ),
                  trailing:
                      const ExcludeSemantics(child: Icon(Icons.chevron_right)),
                  onTap: () => context.push('/auth'),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Card(
              child: Column(
                children: [
                  MergeSemantics(
                    child: ListTile(
                      leading: Icon(
                        Icons.download_outlined,
                        color: palette.accent,
                      ),
                      title: const Text('Verileri Dışa Aktar / Yedekle'),
                      subtitle: const Text('JSON tam yedek veya Markdown (.md)'),
                      trailing: const ExcludeSemantics(
                        child: Icon(Icons.chevron_right),
                      ),
                      onTap: () => showExportDataSheet(context, ref),
                    ),
                  ),
                  const Divider(height: 1),
                  SwitchListTile.adaptive(
                    title: const Text('Anonim Analitik & Çökme Takibi'),
                    subtitle: const Text(
                      'Varsayılan kapalıdır; not ve kitap içerikleri asla paylaşılmaz',
                    ),
                    value: settings.analyticsConsent,
                    onChanged: (val) =>
                        settingsRepo.updateAnalyticsConsent(val),
                  ),
                  const Divider(height: 1),
                  MergeSemantics(
                    child: ListTile(
                      leading: Icon(
                        Icons.privacy_tip_outlined,
                        color: palette.textSecondary,
                      ),
                      title: const Text('KVKK Aydınlatma Metni'),
                      trailing: const ExcludeSemantics(
                        child: Icon(Icons.chevron_right),
                      ),
                      onTap: () => context.push('/kvkk'),
                    ),
                  ),
                  const Divider(height: 1),
                  MergeSemantics(
                    child: ListTile(
                      leading: Icon(
                        Icons.delete_forever_outlined,
                        color: palette.accent,
                      ),
                      title: Text(
                        'Tüm Verileri & Hesabı Sil',
                        style: TextStyle(
                          color: palette.accent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: const Text(
                        'Yerel depo, bildirimler ve varsa bulut hesabı temizlenir',
                      ),
                      onTap: () async {
                        final confirmed = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Tüm veriler silinsin mi?'),
                            content: const Text(
                              'Bu işlem cihazdaki tüm notlarını, kitaplarını, alışkanlıklarını ve varsa bulut oturumunu kalıcı olarak temizler.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.of(ctx).pop(false),
                                child: const Text('İptal'),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.of(ctx).pop(true),
                                child: const Text('Kalıcı Olarak Sil'),
                              ),
                            ],
                          ),
                        );
                        if (confirmed == true && context.mounted) {
                          await AccountDeletionService.deleteAllLocalAndCloudData(
                            store: ref.read(inMemoryStoreProvider),
                            notifications:
                                ref.read(notificationPlannerProvider),
                            firebaseStatus:
                                ref.read(firebaseBootstrapProvider),
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Tüm veriler temizlendi'),
                              ),
                            );
                          }
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Card(
              child: MergeSemantics(
                child: ListTile(
                  leading:
                      Icon(Icons.auto_stories_outlined, color: palette.accent),
                  title: const Text('Örnek Kitap & Alışkanlık Verisi Yükle'),
                  subtitle: const Text(
                    'Atomik Alışkanlıklar ve Derin Çalışma notlarıyla hızlıca dene',
                  ),
                  onTap: () {
                    DemoSeed.seed(ref.read(inMemoryStoreProvider));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Örnek kitap notları ve alışkanlıklar yüklendi',
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InlineSettingsHeader extends StatelessWidget {
  const _InlineSettingsHeader();

  @override
  Widget build(BuildContext context) {
    final palette = context.dipnotColors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 12, 0, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Tercihler & Hatırlatıcılar',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: palette.textSecondary,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.4,
                ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            'Alarmlar & Ayarlar',
            style: AppTheme.editorialDisplayStyle(
              context,
              fontSize: 30,
              fontWeight: FontWeight.w600,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _NotificationSettingsCard extends ConsumerWidget {
  const _NotificationSettingsCard({required this.habitSlots});

  final int habitSlots;

  Future<void> _pickReviewTime(
    BuildContext context,
    WidgetRef ref,
    String current,
  ) async {
    final parts = current.split(':');
    final initial = TimeOfDay(
      hour: int.tryParse(parts.firstOrNull ?? '') ?? 9,
      minute: int.tryParse(parts.length > 1 ? parts[1] : '') ?? 0,
    );
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null) return;
    final formatted =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    ref.read(settingsRepositoryProvider).updateDailyReviewTime(formatted);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.dipnotColors;
    final settings = ref.watch(settingsProvider);
    final settingsRepo = ref.watch(settingsRepositoryProvider);
    final planner = ref.watch(notificationPlannerProvider);
    final notifStatus = ref.watch(notificationStatusProvider).value;
    final granted = notifStatus?.notificationsGranted ?? false;
    final exactGranted = notifStatus?.exactAlarmGranted ?? false;

    final notifSound =
        SoundCatalog.notificationById(settings.notificationSoundId);
    final alarmSound = SoundCatalog.alarmById(settings.alarmSoundId);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Bildirimler & Özel Sesler',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: (granted ? palette.success : palette.accent)
                        .withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(
                      DipnotDesignConfig.pillRadius,
                    ),
                  ),
                  child: Text(
                    granted ? 'İzin Açık' : 'İzin Kapalı',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: granted ? palette.success : palette.accent,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
              ],
            ),
            if (!granted) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: palette.secondarySurface,
                  borderRadius:
                      BorderRadius.circular(DipnotDesignConfig.inputRadius),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Bildirim izni kapalı olduğu için günlük tekrar ve alışkanlık hatırlatıcıları zamanlanamıyor.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        FilledButton.tonal(
                          onPressed: () async {
                            final ok =
                                await planner.requestNotificationPermission();
                            if (!ok) {
                              await planner.openSystemNotificationSettings();
                            }
                            ref.invalidate(notificationStatusProvider);
                          },
                          child: const Text('İzin Ver / Ayarları Aç'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
            if (habitSlots > kHabitSlotWarningThreshold) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: palette.accent.withValues(alpha: 0.12),
                  borderRadius:
                      BorderRadius.circular(DipnotDesignConfig.inputRadius),
                ),
                child: Text(
                  'Alışkanlık bildirim slotların $habitSlots adede ulaştı (40 üstü iOS\'ta tek seferlik görev slotlarını daraltabilir).',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: palette.accent,
                      ),
                ),
              ),
            ],
            const SizedBox(height: 8),
            MergeSemantics(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.schedule, color: palette.accent),
                title: const Text('Günlük Özet Bildirim Saati'),
                subtitle: Text('Her gün ${settings.dailyReviewTime}'),
                trailing: const ExcludeSemantics(
                  child: Icon(Icons.edit_outlined, size: 18),
                ),
                onTap: () =>
                    _pickReviewTime(context, ref, settings.dailyReviewTime),
              ),
            ),
            MergeSemantics(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.music_note_outlined, color: palette.accent),
                title: const Text('Bildirim Sesi'),
                subtitle:
                    Text('${notifSound.title} · ${notifSound.description}'),
                trailing:
                    const ExcludeSemantics(child: Icon(Icons.chevron_right)),
                onTap: () => showSoundPickerSheet(
                  context,
                  ref,
                  category: SoundCategory.notification,
                ),
              ),
            ),
            MergeSemantics(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.alarm_on_outlined, color: palette.accent),
                title: const Text('Alarm Sesi'),
                subtitle:
                    Text('${alarmSound.title} · ${alarmSound.description}'),
                trailing:
                    const ExcludeSemantics(child: Icon(Icons.chevron_right)),
                onTap: () => showSoundPickerSheet(
                  context,
                  ref,
                  category: SoundCategory.alarm,
                ),
              ),
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Tam Dakika Zamanlama (Android 14+)'),
              subtitle: Text(
                exactGranted
                    ? 'Tam dakika alarm izni etkin'
                    : 'Kapalıysa pil dostu yaklaşık zamanlama kullanılır',
              ),
              value: settings.exactAlarmEnabled && exactGranted,
              onChanged: (val) async {
                if (val && !exactGranted) {
                  final ok = await planner.requestExactAlarmPermission();
                  settingsRepo.updateExactAlarmEnabled(ok);
                } else {
                  settingsRepo.updateExactAlarmEnabled(val);
                }
                ref.invalidate(notificationStatusProvider);
              },
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () async {
                    await planner.sendTestNotification(
                      soundId: settings.notificationSoundId,
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Test bildirimi tetiklendi (${notifSound.title})',
                          ),
                        ),
                      );
                    }
                  },
                  icon: const Icon(
                    Icons.notifications_active_outlined,
                    size: 18,
                  ),
                  label: const Text('Test Bildirimi Gönder'),
                ),
                OutlinedButton.icon(
                  onPressed: () => showBatteryOptimizationGuideSheet(
                    context,
                    onOpenSystemSettings:
                        planner.openSystemNotificationSettings,
                  ),
                  icon: const Icon(Icons.battery_saver_outlined, size: 18),
                  label: const Text('Pil Optimizasyonu Rehberi'),
                ),
                OutlinedButton.icon(
                  key: const Key('preview_fullscreen_alarm_button'),
                  onPressed: () => context.push('/alarm/preview'),
                  icon: const Icon(Icons.alarm, size: 18),
                  label: const Text('Tam Ekran Alarmı Önizle'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
