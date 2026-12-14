import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Turkish-first voice dictation adapter over `speech_to_text`.
class VoiceDictationService {
  VoiceDictationService({SpeechToText? speech})
      : _speech = speech ?? SpeechToText();

  final SpeechToText _speech;
  bool _initialized = false;
  String _preferredLocaleId = 'tr_TR';

  bool get isListening => _speech.isListening;

  Future<bool> initialize() async {
    if (_initialized) return true;
    try {
      final ok = await _speech.initialize(
        onError: (err) => debugPrint('Speech error: ${err.errorMsg}'),
      );
      if (!ok) return false;

      final locales = await _speech.locales();
      final turkish = locales.where(
        (l) => l.localeId.toLowerCase().startsWith('tr'),
      );
      if (turkish.isNotEmpty) {
        _preferredLocaleId = turkish.first.localeId;
      } else {
        final system = await _speech.systemLocale();
        if (system != null) {
          _preferredLocaleId = system.localeId;
        }
      }
      _initialized = true;
      return true;
    } catch (e) {
      debugPrint('VoiceDictationService init failed: $e');
      return false;
    }
  }

  Future<bool> startListening({
    required void Function(String recognizedText, bool isFinal) onResult,
  }) async {
    final ready = await initialize();
    if (!ready) return false;

    await _speech.listen(
      listenOptions: SpeechListenOptions(
        localeId: _preferredLocaleId,
        listenMode: ListenMode.dictation,
        partialResults: true,
        cancelOnError: true,
      ),
      onResult: (result) {
        onResult(result.recognizedWords, result.finalResult);
      },
    );
    return true;
  }

  Future<void> stop() async {
    try {
      await _speech.stop();
    } catch (_) {}
  }

  Future<void> cancel() async {
    try {
      await _speech.cancel();
    } catch (_) {}
  }
}
