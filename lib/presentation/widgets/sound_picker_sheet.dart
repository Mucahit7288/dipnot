import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/audio/sound_catalog.dart';
import '../../core/design/design_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../providers/app_providers.dart';

Future<void> showSoundPickerSheet(
  BuildContext context,
  WidgetRef ref, {
  required SoundCategory category,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _SoundPickerSheet(category: category),
  );
}

class _SoundPickerSheet extends ConsumerWidget {
  const _SoundPickerSheet({required this.category});

  final SoundCategory category;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.dipnotColors;
    final settings = ref.watch(settingsProvider);
    final preview = ref.watch(soundPreviewServiceProvider);
    final sounds = category == SoundCategory.notification
        ? SoundCatalog.notificationSounds
        : SoundCatalog.alarmSounds;
    final currentId = category == SoundCategory.notification
        ? settings.notificationSoundId
        : settings.alarmSoundId;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            category == SoundCategory.notification
                ? 'Bildirim Sesi Seç'
                : 'Alarm Sesi Seç',
            style: AppTheme.editorialDisplayStyle(
              context,
              fontSize: 24,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${sounds.length} stüdyo kalitesinde ses · Dokunduğunda anında önizleyebilirsin.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: palette.textSecondary,
                ),
          ),
          const SizedBox(height: 16),
          ...sounds.map((sound) {
            final selected = sound.id == currentId;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                color: selected
                    ? palette.secondarySurface
                    : palette.cardSurface,
                shape: RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(DipnotDesignConfig.bentoRadius),
                  side: BorderSide(
                    color: selected ? palette.accent : palette.borderSubtle,
                    width: selected ? 1.4 : DipnotDesignConfig.hairline,
                  ),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
                  leading: Icon(
                    selected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    color: selected ? palette.accent : palette.textSecondary,
                  ),
                  title: Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        sound.title,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? palette.cardSurface
                              : palette.secondarySurface,
                          borderRadius: BorderRadius.circular(
                            DipnotDesignConfig.pillRadius,
                          ),
                        ),
                        child: Text(
                          sound.durationLabel,
                          style:
                              Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: palette.textSecondary,
                                    fontWeight: FontWeight.w600,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                        ),
                      ),
                    ],
                  ),
                  subtitle: Text(
                    sound.description,
                    style: TextStyle(color: palette.textSecondary),
                  ),
                  trailing: IconButton(
                    icon: Icon(Icons.volume_up_outlined, color: palette.accent),
                    tooltip: 'Sesi dinle',
                    constraints: const BoxConstraints(
                      minWidth: DipnotDesignConfig.minTouchTarget,
                      minHeight: DipnotDesignConfig.minTouchTarget,
                    ),
                    onPressed: () => preview.playOnce(sound),
                  ),
                  onTap: () {
                    final repo = ref.read(settingsRepositoryProvider);
                    if (category == SoundCategory.notification) {
                      repo.updateNotificationSoundId(sound.id);
                    } else {
                      repo.updateAlarmSoundId(sound.id);
                    }
                    preview.playOnce(sound);
                  },
                ),
              ),
            );
          }),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: () {
              preview.stop();
              Navigator.of(context).pop();
            },
            child: const Text('Tamam'),
          ),
        ],
      ),
    );
  }
}
