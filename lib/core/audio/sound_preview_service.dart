import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import 'sound_catalog.dart';

/// Plays in-app previews and looping alarm audio safely across platforms/tests.
class SoundPreviewService {
  AudioPlayer? _player;

  AudioPlayer _ensurePlayer() {
    return _player ??= AudioPlayer();
  }

  Future<void> playOnce(DipnotSound sound) async {
    try {
      final player = _ensurePlayer();
      await player.stop();
      await player.setReleaseMode(ReleaseMode.stop);
      await player.play(AssetSource(sound.assetPath));
    } catch (e) {
      debugPrint('SoundPreviewService.playOnce ignored: $e');
    }
  }

  Future<void> startAlarmLoop(DipnotSound sound) async {
    try {
      final player = _ensurePlayer();
      await player.stop();
      await player.setReleaseMode(ReleaseMode.loop);
      await player.play(AssetSource(sound.assetPath));
    } catch (e) {
      debugPrint('SoundPreviewService.startAlarmLoop ignored: $e');
    }
  }

  Future<void> stop() async {
    try {
      await _player?.stop();
    } catch (e) {
      debugPrint('SoundPreviewService.stop ignored: $e');
    }
  }

  Future<void> dispose() async {
    try {
      await _player?.dispose();
      _player = null;
    } catch (_) {}
  }
}
