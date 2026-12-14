import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_colors.dart';
import '../../data/demo/demo_seed.dart';
import '../../domain/models/task.dart';
import '../../domain/services/task_schedule_engine.dart';
import '../providers/app_providers.dart';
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
      appBar: AppBar(title: const Text('Alarmlar & Ayarlar')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Yaklaşan Hatırlatıcılar & Alışkanlıklar',
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: palette.secondarySurface,
                          borderRadius: BorderRadius.circular(10),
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
                              ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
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
                      final scheduleText = task.isHabit
                          ? '${task.repeatType == RepeatType.daily ? "Her gün" : "Haftalık"} · ${task.reminderTime}'
                          : DateFormat('d MMM HH:mm', 'tr_TR')
                              .format(task.reminderAt!);
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          task.alertLevel == AlertLevel.alarm
                              ? Icons.alarm
                              : Icons.notifications_active_outlined,
                          color: task.alertLevel == AlertLevel.alarm
                              ? palette.accent
                              : palette.textSecondary,
                        ),
                        title: Text(
                          task.title,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          [
                            scheduleText,
                            if (streak > 0) '$streak gün seri',
                          ].join(' · '),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => showTaskDetailSheet(context, task),
                      );
                    }),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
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
                        label: Text('Sistem'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        label: Text('Açık'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        label: Text('Koyu'),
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
          const SizedBox(height: 12),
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
                      Text(
                        '${settings.dailyCardLimit} kart',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: palette.accent,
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
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: Icon(Icons.notifications_outlined, color: palette.accent),
              title: const Text('Bildirimler & Özet Saati'),
              subtitle: Text(
                'Planlanan özet saati: ${settings.dailyReviewTime} · İzin ve yerel bildirim planlayıcısı Faz 3b\'de bağlanacak.',
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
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
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/auth'),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: Icon(Icons.auto_stories_outlined, color: palette.accent),
              title: const Text('Örnek Kitap & Alışkanlık Verisi Yükle'),
              subtitle: const Text(
                'Atomik Alışkanlıklar ve Derin Çalışma notlarıyla hızlıca dene',
              ),
              onTap: () {
                DemoSeed.seed(ref.read(inMemoryStoreProvider));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Örnek kitap notları ve alışkanlıklar yüklendi'),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
