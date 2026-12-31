import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/design/design_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../data/widget/home_widget_sync_service.dart';
import '../providers/app_providers.dart';

/// In-app live preview of the Android Home Screen Widget + Pin to Home button.
class HomeWidgetPreviewCard extends ConsumerWidget {
  const HomeWidgetPreviewCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(storeRevisionProvider);
    final store = ref.watch(inMemoryStoreProvider);
    final snap = HomeWidgetSyncService.buildSnapshot(store);
    final palette = context.dipnotColors;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Ana Ekran Widget\'ı',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              'Günün alıntısını, bekleyen kart sayısını ve tek dokunuşla + hızlı eklemeyi telefonunun ana ekranında taşı.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: palette.textSecondary,
                  ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: DipnotColors.light.background,
                borderRadius:
                    BorderRadius.circular(DipnotDesignConfig.cardRadius),
                border: Border.all(
                  color: DipnotColors.light.borderSubtle,
                  width: DipnotDesignConfig.hairline,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'GÜNÜN DİPNOTU',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: DipnotColors.light.accent,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.0,
                            ),
                      ),
                      const Spacer(),
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: DipnotColors.light.accent,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.add,
                          size: 16,
                          color: DipnotColors.light.onAccent,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    snap.quoteText,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.quoteStyle(
                      context,
                      fontSize: 15.5,
                      height: 1.44,
                      color: DipnotColors.light.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          snap.quoteSource,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: DipnotColors.light.textSecondary,
                                  ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: DipnotColors.light.secondarySurface,
                          borderRadius: BorderRadius.circular(
                            DipnotDesignConfig.pillRadius,
                          ),
                        ),
                        child: Text(
                          '${snap.dueCardsCount} kart · ${snap.dueTasksCount} görev',
                          style:
                              Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: DipnotColors.light.textPrimary,
                                    fontWeight: FontWeight.w700,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () async {
                await HomeWidgetSyncService.sync(store);
                final ok = await HomeWidgetSyncService.requestPinWidget();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        ok
                            ? 'Widget ana ekrana eklenmek üzere istendi'
                            : 'Ana ekrana basılı tutup Widgetlar > Dipnot üzerinden ekleyebilirsin',
                      ),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.widgets_outlined),
              label: const Text('Ana Ekrana Ekle'),
            ),
          ],
        ),
      ),
    );
  }
}
