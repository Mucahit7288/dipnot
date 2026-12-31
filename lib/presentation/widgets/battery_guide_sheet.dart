import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

Future<void> showBatteryOptimizationGuideSheet(
  BuildContext context, {
  required VoidCallback onOpenSystemSettings,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (ctx) {
      final palette = ctx.dipnotColors;
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Bildirimlerin Gecikmemesi İçin Pil Rehberi',
              style: Theme.of(ctx)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              'Bazı Android üreticileri arka plan bildirimlerini ve alarmları pil tasarrufu adına durdurabilir:',
              style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                    color: palette.textSecondary,
                  ),
            ),
            const SizedBox(height: 14),
            const _BrandGuideTile(
              brand: 'Xiaomi / Redmi / POCO (MIUI / HyperOS)',
              steps:
                  'Ayarlar > Uygulamalar > Dipnot > Pil Tasarrufu > "Kısıtlama yok" seç ve "Otomatik başlatma"yı aç.',
            ),
            const SizedBox(height: 10),
            const _BrandGuideTile(
              brand: 'Samsung (One UI)',
              steps:
                  'Ayarlar > Uygulamalar > Dipnot > Pil > "Kısıtlanmamış" olarak işaretle.',
            ),
            const SizedBox(height: 10),
            const _BrandGuideTile(
              brand: 'Huawei / Honor / Oppo',
              steps:
                  'Uygulama Başlatma ekranında Dipnot için otomatik yönetimi kapatıp "Arka planda çalıştır"ı aç.',
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: () {
                Navigator.of(ctx).pop();
                onOpenSystemSettings();
              },
              icon: const Icon(Icons.settings_outlined),
              label: const Text('Uygulama Sistem Ayarlarını Aç'),
            ),
          ],
        ),
      );
    },
  );
}

class _BrandGuideTile extends StatelessWidget {
  const _BrandGuideTile({
    required this.brand,
    required this.steps,
  });

  final String brand;
  final String steps;

  @override
  Widget build(BuildContext context) {
    final palette = context.dipnotColors;
    return Card(
      color: palette.secondarySurface,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              brand,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              steps,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: palette.textSecondary,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
