import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/audio/sound_catalog.dart';
import '../../core/theme/app_colors.dart';
import '../providers/app_providers.dart';

Future<void> showSoundPickerSheet(
  BuildContext context,
  WidgetRef ref, {
  required SoundCategory category,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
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

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            category == SoundCategory.notification
                ? 'Bildirim Sesi Seç'
                : 'Alarm Sesi Seç',
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            'Dokunduğunda sesi anında önizleyebilirsin.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: palette.textSecondary,
                ),
          ),
          const SizedBox(height: 14),
          ...sounds.map((sound) {
            final selected = sound.id == currentId;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                color: selected ? palette.secondarySurface : null,
                child: ListTile(
                  leading: Icon(
                    selected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    color: selected ? palette.accent : palette.textSecondary,
                  ),
                  title: Text(
                    sound.title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(sound.description),
                  trailing: IconButton(
                    icon: Icon(Icons.volume_up_outlined, color: palette.accent),
                    tooltip: 'Sesi dinle',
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
