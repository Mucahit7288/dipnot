import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../providers/app_providers.dart';

/// Contextual notification permission sheet per PRD v1.4 §6.3.
///
/// Shown right after the user saves their first note or first reminder task
/// (max 2 times if the user chooses "Şimdi değil").
Future<void> maybeShowContextualNotificationPrompt(
  BuildContext context,
  WidgetRef ref, {
  required String surface,
  bool forceForTest = false,
}) async {
  if (!forceForTest && (kIsWeb || (!Platform.isAndroid && !Platform.isIOS))) {
    return;
  }

  final settings = ref.read(settingsProvider);
  if (settings.notificationPermissionAskedCount >= 2) return;

  final planner = ref.read(notificationPlannerProvider);
  final status = await planner.refreshPermissions();
  if (!forceForTest && status.notificationsGranted) return;
  if (!context.mounted) return;

  ref.read(settingsRepositoryProvider).incrementNotificationPermissionAskedCount();

  final title = surface == 'first_task'
      ? 'Bu hatırlatmayı zamanında göndereyim mi?'
      : 'Bu notu yarın sana hatırlatayım mı?';

  await showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (ctx) {
      final palette = ctx.dipnotColors;
      return Padding(
        padding: const EdgeInsets.fromLTRB(24, 4, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CircleAvatar(
              radius: 26,
              backgroundColor: palette.secondarySurface,
              foregroundColor: palette.accent,
              child: const Icon(Icons.notifications_active_outlined, size: 28),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Dipnot yalnızca seçtiğin saatte günlük özet ve kurduğun alışkanlık hatırlatıcılarını gönderir. Gereksiz bildirim yok.',
              textAlign: TextAlign.center,
              style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                    color: palette.textSecondary,
                  ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () async {
                Navigator.of(ctx).pop();
                if (status.permanentlyDenied) {
                  await planner.openSystemNotificationSettings();
                } else {
                  await planner.requestNotificationPermission();
                }
                await planner.replan(ref.read(inMemoryStoreProvider));
              },
              child: const Text('Evet, Hatırlat'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Şimdi değil'),
            ),
          ],
        ),
      );
    },
  );
}
