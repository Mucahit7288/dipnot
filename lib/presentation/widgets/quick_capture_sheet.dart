import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/logical_date.dart';
import '../../data/capture/voice_dictation_service.dart';
import '../../domain/models/note.dart';
import '../../domain/models/source.dart';
import '../../domain/models/task.dart';
import '../providers/app_providers.dart';
import 'notification_permission_sheet.dart';
import 'ocr_capture_sheet.dart';

enum _CaptureMode { note, task }

const _weekdayChips = <int, String>{
  1: 'Pzt',
  2: 'Sal',
  3: 'Çar',
  4: 'Per',
  5: 'Cum',
  6: 'Cmt',
  7: 'Paz',
};

Future<void> showQuickCaptureSheet(
  BuildContext context, {
  String? initialSourceId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _QuickCaptureSheet(initialSourceId: initialSourceId),
  );
}

class _QuickCaptureSheet extends ConsumerStatefulWidget {
  const _QuickCaptureSheet({this.initialSourceId});

  final String? initialSourceId;

  @override
  ConsumerState<_QuickCaptureSheet> createState() => _QuickCaptureSheetState();
}

class _QuickCaptureSheetState extends ConsumerState<_QuickCaptureSheet> {
  _CaptureMode _mode = _CaptureMode.note;

  late final TextEditingController _contentController;
  late final TextEditingController _reflectionController;
  late final TextEditingController _pageController;
  late final TextEditingController _tagsController;
  late final TextEditingController _taskTitleController;

  String _selectedSourceId = kGeneralSourceId;
  bool _dueImmediately = false;
  CaptureMethod _captureMethod = CaptureMethod.text;
  final VoiceDictationService _voiceService = VoiceDictationService();
  bool _isDictating = false;
  String _voiceBaseText = '';
  RepeatType _repeatType = RepeatType.none;
  final Set<int> _repeatDays = {1, 3, 5};
  String? _reminderTime;
  String? _dueDateKey;
  DateTime? _reminderAt;
  AlertLevel _alertLevel = AlertLevel.standard;

  @override
  void initState() {
    super.initState();
    _contentController = TextEditingController();
    _reflectionController = TextEditingController();
    _pageController = TextEditingController();
    _tagsController = TextEditingController();
    _taskTitleController = TextEditingController();

    final settings = ref.read(settingsProvider);
    _selectedSourceId = widget.initialSourceId ?? settings.lastUsedSourceId;
  }

  @override
  void dispose() {
    _voiceService.cancel();
    _contentController.dispose();
    _reflectionController.dispose();
    _pageController.dispose();
    _tagsController.dispose();
    _taskTitleController.dispose();
    super.dispose();
  }

  List<String> _parseTags(String raw) {
    return raw
        .split(RegExp(r'[\s,]+'))
        .map((t) => t.trim().replaceFirst(RegExp(r'^#+'), ''))
        .where((t) => t.isNotEmpty)
        .toSet()
        .toList();
  }

  Future<void> _createNewSourceDialog() async {
    final titleCtrl = TextEditingController();
    final authorCtrl = TextEditingController();

    final created = await showDialog<Source>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Yeni Kaynak / Kitap'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Kitap veya kaynak adı',
                hintText: 'Örn. Atomik Alışkanlıklar',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: authorCtrl,
              decoration: const InputDecoration(
                labelText: 'Yazar (isteğe bağlı)',
                hintText: 'Örn. James Clear',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('İptal'),
          ),
          FilledButton(
            onPressed: () {
              final title = titleCtrl.text.trim();
              if (title.isEmpty) return;
              final src = ref.read(sourceRepositoryProvider).createSource(
                    title: title,
                    author: authorCtrl.text.trim(),
                  );
              Navigator.of(ctx).pop(src);
            },
            child: const Text('Oluştur'),
          ),
        ],
      ),
    );

    titleCtrl.dispose();
    authorCtrl.dispose();

    if (created != null && mounted) {
      setState(() => _selectedSourceId = created.id);
    }
  }

  Future<void> _pickReminderTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 21, minute: 0),
    );
    if (picked == null) return;
    final hh = picked.hour.toString().padLeft(2, '0');
    final mm = picked.minute.toString().padLeft(2, '0');
    setState(() => _reminderTime = '$hh:$mm');
  }

  Future<void> _pickOneOffReminder() async {
    final now = DateTime.now();
    final base = _reminderAt ?? now.add(const Duration(hours: 1));
    final date = await showDatePicker(
      context: context,
      initialDate: base,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 3),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(base),
    );
    if (time == null) return;
    setState(() {
      _reminderAt = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
      _dueDateKey = dateKey(date);
    });
  }

  void _save() {
    final todayKey = ref.read(todayKeyProvider);

    if (_mode == _CaptureMode.note) {
      final content = _contentController.text.trim();
      if (content.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Lütfen bir alıntı veya not yaz')),
        );
        return;
      }

      final wasFirstNote =
          ref.read(noteRepositoryProvider).getActiveNotes().isEmpty;
      final hostContext = rootNavigatorKey.currentContext ?? context;

      ref.read(noteRepositoryProvider).createNote(
            sourceId: _selectedSourceId,
            content: content,
            reflection: _reflectionController.text.trim(),
            pageNumber: _pageController.text.trim(),
            tags: _parseTags(_tagsController.text),
            captureMethod: _captureMethod,
            todayKey: todayKey,
            dueImmediately: _dueImmediately,
          );

      Navigator.of(context).pop();
      ScaffoldMessenger.of(hostContext).showSnackBar(
        SnackBar(
          content: Text(
            _dueImmediately
                ? 'Not kaydedildi ve Bugün kartlarına eklendi'
                : 'Not kaydedildi (ilk tekrar yarın)',
          ),
        ),
      );
      if (wasFirstNote && hostContext.mounted) {
        maybeShowContextualNotificationPrompt(
          hostContext,
          ref,
          surface: 'first_note',
        );
      }
      return;
    }

    final title = _taskTitleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen bir görev veya alışkanlık yaz')),
      );
      return;
    }

    final hasReminder = _reminderTime != null || _reminderAt != null;
    final hostContext = rootNavigatorKey.currentContext ?? context;

    ref.read(taskRepositoryProvider).createTask(
          title: title,
          repeatType: _repeatType,
          repeatDays: _repeatType == RepeatType.weekly
              ? (_repeatDays.toList()..sort())
              : const [],
          reminderTime: _repeatType == RepeatType.none ? null : _reminderTime,
          dueDateKey:
              _repeatType == RepeatType.none ? (_dueDateKey ?? todayKey) : null,
          reminderAt: _repeatType == RepeatType.none ? _reminderAt : null,
          alertLevel: _alertLevel,
        );

    Navigator.of(context).pop();
    ScaffoldMessenger.of(hostContext).showSnackBar(
      const SnackBar(content: Text('Bugün listesine eklendi')),
    );
    if (hasReminder && hostContext.mounted) {
      maybeShowContextualNotificationPrompt(
        hostContext,
        ref,
        surface: 'first_task',
      );
    }
  }

  Future<void> _openOcrScanner() async {
    final scanned = await showOcrCaptureSheet(context);
    if (scanned == null || scanned.trim().isEmpty || !mounted) return;
    setState(() {
      _mode = _CaptureMode.note;
      _captureMethod = CaptureMethod.ocr;
      final existing = _contentController.text.trim();
      _contentController.text =
          existing.isEmpty ? scanned : '$existing\n\n$scanned';
    });
  }

  Future<void> _toggleVoiceDictation() async {
    if (_isDictating) {
      await _voiceService.stop();
      if (mounted) setState(() => _isDictating = false);
      return;
    }

    _voiceBaseText = _contentController.text.trim();
    final started = await _voiceService.startListening(
      onResult: (words, isFinal) {
        if (!mounted) return;
        setState(() {
          _mode = _CaptureMode.note;
          _captureMethod = CaptureMethod.voice;
          final combined = _voiceBaseText.isEmpty
              ? words
              : '$_voiceBaseText $words'.trim();
          _contentController.text = combined;
          if (isFinal) {
            _isDictating = false;
          }
        });
      },
    );

    if (!mounted) return;
    if (!started) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Sesli dikte için mikrofon izni gerekli veya cihazda konuşma tanıma servisi kullanılamıyor.',
          ),
        ),
      );
      return;
    }

    setState(() {
      _mode = _CaptureMode.note;
      _captureMethod = CaptureMethod.voice;
      _isDictating = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final sources = ref.watch(activeSourcesProvider);
    final palette = context.dipnotColors;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    final validSourceId = sources.any((s) => s.id == _selectedSourceId)
        ? _selectedSourceId
        : kGeneralSourceId;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 4, 20, bottomInset + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: SegmentedButton<_CaptureMode>(
                  segments: const [
                    ButtonSegment(
                      value: _CaptureMode.note,
                      icon: Icon(Icons.edit_note),
                      label: Text('Not Yaz'),
                    ),
                    ButtonSegment(
                      value: _CaptureMode.task,
                      icon: Icon(Icons.check_circle_outline),
                      label: Text('Hızlı Görev'),
                    ),
                  ],
                  selected: {_mode},
                  onSelectionChanged: (v) => setState(() => _mode = v.first),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              ActionChip(
                avatar: Icon(
                  Icons.document_scanner_outlined,
                  size: 16,
                  color: palette.accent,
                ),
                label: const Text('Kamera OCR'),
                onPressed: _openOcrScanner,
              ),
              ActionChip(
                avatar: Icon(
                  _isDictating ? Icons.stop_circle_outlined : Icons.mic_none,
                  size: 16,
                  color: _isDictating ? palette.onAccent : palette.accent,
                ),
                backgroundColor: _isDictating ? palette.accent : null,
                label: Text(
                  _isDictating ? 'Dinleniyor · Durdur' : 'Sesli Dikte',
                  style: TextStyle(
                    color: _isDictating ? palette.onAccent : null,
                  ),
                ),
                onPressed: _toggleVoiceDictation,
              ),
            ],
          ),
          if (_isDictating) ...[
            const SizedBox(height: 10),
            Semantics(
              container: true,
              liveRegion: true,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: palette.accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border:
                      Border.all(color: palette.accent.withValues(alpha: 0.4)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.graphic_eq, color: palette.accent, size: 18),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Türkçe sesli dikte açık — konuşmaya başlayabilirsin...',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          if (_mode == _CaptureMode.note) ...[
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: validSourceId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Kaynak / Kitap',
                    ),
                    items: sources
                        .map(
                          (s) => DropdownMenuItem(
                            value: s.id,
                            child: Text(
                              s.title,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _selectedSourceId = value);
                      }
                    },
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  onPressed: _createNewSourceDialog,
                  icon: const Icon(Icons.add),
                  tooltip: 'Yeni kaynak oluştur',
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('note_content_field'),
              controller: _contentController,
              maxLines: 4,
              minLines: 3,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Alıntı veya önemli not',
                hintText: 'Örn. Küçük alışkanlıklar bileşik etki yaratır...',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _reflectionController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Kendi yorumun (isteğe bağlı)',
                hintText: 'Bu benim için neden önemli?',
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                SizedBox(
                  width: 110,
                  child: TextField(
                    controller: _pageController,
                    keyboardType: TextInputType.text,
                    decoration: const InputDecoration(
                      labelText: 'Sayfa',
                      hintText: '42',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _tagsController,
                    decoration: const InputDecoration(
                      labelText: 'Etiketler',
                      hintText: '#alışkanlık #odak',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Bugün kartlarına hemen ekle'),
              subtitle: const Text(
                'Kapalıysa Leitner Basamak 1 gereği yarın sorulur',
              ),
              value: _dueImmediately,
              onChanged: (v) => setState(() => _dueImmediately = v),
            ),
          ] else ...[
            TextField(
              key: const Key('task_title_field'),
              controller: _taskTitleController,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Görev veya alışkanlık',
                hintText: 'Örn. Her akşam 10 sayfa kitap oku',
              ),
            ),
            const SizedBox(height: 12),
            SegmentedButton<RepeatType>(
              segments: const [
                ButtonSegment(value: RepeatType.none, label: Text('Tek Seferlik')),
                ButtonSegment(value: RepeatType.daily, label: Text('Her Gün')),
                ButtonSegment(value: RepeatType.weekly, label: Text('Haftalık')),
              ],
              selected: {_repeatType},
              onSelectionChanged: (v) => setState(() => _repeatType = v.first),
            ),
            if (_repeatType == RepeatType.weekly) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                children: _weekdayChips.entries.map((entry) {
                  final isSelected = _repeatDays.contains(entry.key);
                  return FilterChip(
                    label: Text(entry.value),
                    selected: isSelected,
                    labelStyle: TextStyle(
                      color:
                          isSelected ? palette.onAccent : palette.textPrimary,
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.w500,
                    ),
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _repeatDays.add(entry.key);
                        } else if (_repeatDays.length > 1) {
                          _repeatDays.remove(entry.key);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
            ],
            if (_repeatType == RepeatType.none) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: _pickOneOffReminder,
                    icon: const Icon(Icons.notifications_active_outlined, size: 18),
                    label: Text(
                      _reminderAt == null
                          ? 'Hatırlatıcı zamanı seç'
                          : DateFormat('d MMM HH:mm', 'tr_TR')
                              .format(_reminderAt!),
                    ),
                  ),
                  if (_reminderAt != null)
                    IconButton(
                      onPressed: () => setState(() {
                        _reminderAt = null;
                        _dueDateKey = null;
                      }),
                      icon: const Icon(Icons.close, size: 18),
                      tooltip: 'Hatırlatıcı zamanını temizle',
                    ),
                ],
              ),
            ] else ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: _pickReminderTime,
                    icon: const Icon(Icons.schedule, size: 18),
                    label: Text(
                      _reminderTime == null
                          ? 'Hatırlatma saati seç'
                          : 'Saat: $_reminderTime',
                    ),
                  ),
                  if (_reminderTime != null)
                    IconButton(
                      onPressed: () => setState(() => _reminderTime = null),
                      icon: const Icon(Icons.close, size: 18),
                      tooltip: 'Hatırlatma saatini temizle',
                    ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            SegmentedButton<AlertLevel>(
              segments: const [
                ButtonSegment(
                  value: AlertLevel.standard,
                  icon: Icon(Icons.notifications_none, size: 17),
                  label: Text('Bildirim'),
                ),
                ButtonSegment(
                  value: AlertLevel.alarm,
                  icon: Icon(Icons.alarm, size: 17),
                  label: Text('Tam Ekran Alarm'),
                ),
              ],
              selected: {_alertLevel},
              onSelectionChanged: (v) => setState(() => _alertLevel = v.first),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('save_capture_button'),
            onPressed: _save,
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
  }
}
