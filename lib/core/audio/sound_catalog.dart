import 'package:flutter/foundation.dart';

enum SoundCategory { notification, alarm }

@immutable
class DipnotSound {
  const DipnotSound({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.assetPath,
  });

  final String id;
  final String title;
  final String description;
  final SoundCategory category;

  /// Relative asset path for `audioplayers` (`AssetSource`), e.g. `sounds/dipnot_chime_warm.wav`.
  final String assetPath;

  /// Android `res/raw` resource name (without extension).
  String get androidRawResource => id;
}

class SoundCatalog {
  const SoundCatalog._();

  static const List<DipnotSound> notificationSounds = [
    DipnotSound(
      id: 'dipnot_chime_warm',
      title: 'Sıcak Kalimba',
      description: 'Yumuşak iki notalı ahşap tını (C5 → G5)',
      category: SoundCategory.notification,
      assetPath: 'sounds/dipnot_chime_warm.wav',
    ),
    DipnotSound(
      id: 'dipnot_chime_bell',
      title: 'Kitap Zili',
      description: 'Sakin masa başı pirinç çanı',
      category: SoundCategory.notification,
      assetPath: 'sounds/dipnot_chime_bell.wav',
    ),
    DipnotSound(
      id: 'dipnot_chime_harp',
      title: 'Editoryal Arp',
      description: 'Hafif yükselen dört notalı arpej',
      category: SoundCategory.notification,
      assetPath: 'sounds/dipnot_chime_harp.wav',
    ),
  ];

  static const List<DipnotSound> alarmSounds = [
    DipnotSound(
      id: 'dipnot_alarm_sunrise',
      title: 'Gün Doğumu Marimba',
      description: 'Sıcak ve kademeli sabah akorları (6 sn döngü)',
      category: SoundCategory.alarm,
      assetPath: 'sounds/dipnot_alarm_sunrise.wav',
    ),
    DipnotSound(
      id: 'dipnot_alarm_bowl',
      title: 'Tibet Kasesi',
      description: 'Derin rezonanslı odak ve farkındalık sesi',
      category: SoundCategory.alarm,
      assetPath: 'sounds/dipnot_alarm_bowl.wav',
    ),
    DipnotSound(
      id: 'dipnot_alarm_classic',
      title: 'Net Sabah Çanı',
      description: 'Yumuşak ama uykudan ayıran ikili zil',
      category: SoundCategory.alarm,
      assetPath: 'sounds/dipnot_alarm_classic.wav',
    ),
  ];

  static DipnotSound notificationById(String id) {
    return notificationSounds.firstWhere(
      (s) => s.id == id,
      orElse: () => notificationSounds.first,
    );
  }

  static DipnotSound alarmById(String id) {
    return alarmSounds.firstWhere(
      (s) => s.id == id,
      orElse: () => alarmSounds.first,
    );
  }
}
