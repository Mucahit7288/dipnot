import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../data/capture/ocr_capture_service.dart';

Future<String?> showOcrCaptureSheet(BuildContext context) {
  return showModalBottomSheet<String>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => const _OcrCaptureSheet(),
  );
}

class _OcrCaptureSheet extends StatefulWidget {
  const _OcrCaptureSheet();

  @override
  State<_OcrCaptureSheet> createState() => _OcrCaptureSheetState();
}

class _OcrCaptureSheetState extends State<_OcrCaptureSheet> {
  final OcrCaptureService _ocrService = OcrCaptureService();
  final TextEditingController _textController = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _scan(ImageSource source) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _ocrService.pickAndRecognize(source);
      if (!mounted) return;
      if (result == null) {
        setState(() => _loading = false);
        return;
      }
      if (result.cleanedText.isEmpty) {
        setState(() {
          _loading = false;
          _error = 'Görselde okunabilir bir metin bulunamadı. Daha net bir çekim deneyebilirsin.';
        });
        return;
      }
      setState(() {
        _textController.text = result.cleanedText;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Metin tarama başlatılamadı: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.dipnotColors;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 4, 20, bottomInset + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Sayfadan Metin Tara (Cihaz İçi OCR)',
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            'Kitap sayfasını çek veya galeriden seç; satır sonları otomatik birleştirilir, aktarmadan önce düzenleyebilirsin.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: palette.textSecondary,
                ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: _loading ? null : () => _scan(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt_outlined),
                  label: const Text('Kamera'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _loading ? null : () => _scan(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Galeri'),
                ),
              ),
            ],
          ),
          if (_loading) ...[
            const SizedBox(height: 18),
            const Center(
              child: CircularProgressIndicator(
                semanticsLabel: 'Metin taranıyor',
              ),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Semantics(
              container: true,
              liveRegion: true,
              child: Text(
                _error!,
                style: TextStyle(color: palette.accent),
              ),
            ),
          ],
          if (_textController.text.isNotEmpty) ...[
            const SizedBox(height: 16),
            TextField(
              controller: _textController,
              minLines: 4,
              maxLines: 8,
              style: AppTheme.quoteStyle(context, fontSize: 16, height: 1.45),
              decoration: const InputDecoration(
                labelText: 'Tanınan metin (düzenleyebilirsin)',
              ),
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: () {
                final text = _textController.text.trim();
                if (text.isEmpty) return;
                Navigator.of(context).pop(text);
              },
              child: const Text('Nota Aktar'),
            ),
          ],
        ],
      ),
    );
  }
}
