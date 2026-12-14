import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../data/demo/demo_seed.dart';
import '../providers/app_providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.dipnotColors;
    final settings = ref.watch(settingsProvider);
    final settingsRepo = ref.watch(settingsRepositoryProvider);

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
