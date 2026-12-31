import 'package:flutter/foundation.dart';

enum SoundCategory { notification, alarm }

@immutable
class DipnotSound {
  const DipnotSound({
    required this.id,
    required this.title,
    required this.description,
    required this.durationLabel,
    required this.category,
    required this.assetPath,
  });

  final String id;
  final String title;
  final String description;
  final String durationLabel;
  final SoundCategory category;

  /// Relative asset path for `audioplayers` (`AssetSource`), e.g. `sounds/dipnot_chime_warm.wav`.
  final String assetPath;

  /// Android `res/raw` resource name (without extension).
  String get androidRawResource => id;
}

/// Curated Mixkit studio-grade notification and melodic alarm sounds
/// (normalized 44.1kHz 16-bit PCM WAV, click-free fade envelopes).
class SoundCatalog {
  const SoundCatalog._();

  static const List<DipnotSound> notificationSounds = [
    DipnotSound(
      id: 'dipnot_chime_warm',
      title: 'Sayfa Çevirme Çanı',
      description: 'Tek notalı sıcak ve editoryal arayüz tınısı',
      durationLabel: '2 sn',
      category: SoundCategory.notification,
      assetPath: 'sounds/dipnot_chime_warm.wav',
    ),
    DipnotSound(
      id: 'dipnot_chime_bell',
      title: 'Sakin Kitap Zili',
      description: 'Yumuşak yankılı, dinlendirici çan sesi',
      durationLabel: '2 sn',
      category: SoundCategory.notification,
      assetPath: 'sounds/dipnot_chime_bell.wav',
    ),
    DipnotSound(
      id: 'dipnot_chime_harp',
      title: 'Yükselen Çanlar',
      description: 'Ferahlık veren çok notalı zil bildirimi',
      durationLabel: '3 sn',
      category: SoundCategory.notification,
      assetPath: 'sounds/dipnot_chime_harp.wav',
    ),
    DipnotSound(
      id: 'dipnot_chime_positive',
      title: 'Pozitif Tını',
      description: 'Net ve motive edici kısa hatırlatma sesi',
      durationLabel: '3 sn',
      category: SoundCategory.notification,
      assetPath: 'sounds/dipnot_chime_positive.wav',
    ),
    DipnotSound(
      id: 'dipnot_chime_achieve',
      title: 'Başarı Zili',
      description: 'Alışkanlık ve seri tamamlama için parlak çan',
      durationLabel: '2 sn',
      category: SoundCategory.notification,
      assetPath: 'sounds/dipnot_chime_achieve.wav',
    ),
  ];

  static const List<DipnotSound> alarmSounds = [
    DipnotSound(
      id: 'dipnot_alarm_sunrise',
      title: 'Gün Doğumu Melodisi',
      description: 'Yumuşak ve dengeli sabah saati alarm döngüsü',
      durationLabel: '10 sn',
      category: SoundCategory.alarm,
      assetPath: 'sounds/dipnot_alarm_sunrise.wav',
    ),
    DipnotSound(
      id: 'dipnot_alarm_bowl',
      title: 'Huzurlu Arp Akışı',
      description: 'Sakin uyandıran geniş arp geçişi',
      durationLabel: '6 sn',
      category: SoundCategory.alarm,
      assetPath: 'sounds/dipnot_alarm_bowl.wav',
    ),
    DipnotSound(
      id: 'dipnot_alarm_classic',
      title: 'Klasik Melodik Saat',
      description: 'Net ama rahatsız etmeyen melodik saat vuruşu',
      durationLabel: '10 sn',
      category: SoundCategory.alarm,
      assetPath: 'sounds/dipnot_alarm_classic.wav',
    ),
    DipnotSound(
      id: 'dipnot_alarm_gentle',
      title: 'Nazik Çan Alarmı',
      description: 'Kısa ve kibar tekrarlı çan uyarısı',
      durationLabel: '3 sn',
      category: SoundCategory.alarm,
      assetPath: 'sounds/dipnot_alarm_gentle.wav',
    ),
    DipnotSound(
      id: 'dipnot_alarm_flute',
      title: 'Sabah Flütü',
      description: 'Melodik ve sıcak nefesli uyandırma teması',
      durationLabel: '8 sn',
      category: SoundCategory.alarm,
      assetPath: 'sounds/dipnot_alarm_flute.wav',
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
