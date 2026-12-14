import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/utils/ocr_text_cleaner.dart';

class OcrCaptureResult {
  const OcrCaptureResult({
    required this.cleanedText,
    required this.blocks,
  });

  final String cleanedText;
  final List<String> blocks;
}

class OcrCaptureService {
  OcrCaptureService({
    ImagePicker? picker,
  }) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  Future<OcrCaptureResult?> pickAndRecognize(ImageSource source) async {
    final picked = await _picker.pickImage(
      source: source,
      imageQuality: 92,
      maxWidth: 2400,
    );
    if (picked == null) return null;

    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final inputImage = InputImage.fromFilePath(picked.path);
      final recognized = await recognizer.processImage(inputImage);
      final blocks = recognized.blocks
          .map((b) => cleanOcrText(b.text))
          .where((t) => t.isNotEmpty)
          .toList();
      final fullCleaned = cleanOcrText(recognized.text);
      return OcrCaptureResult(
        cleanedText: fullCleaned,
        blocks: blocks,
      );
    } catch (e) {
      debugPrint('OCR recognition error: $e');
      rethrow;
    } finally {
      await recognizer.close();
    }
  }
}
