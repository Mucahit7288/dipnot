import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/logical_date.dart';
import '../../domain/models/note.dart';
import '../../domain/models/task.dart';
import '../providers/app_providers.dart';
import 'notification_permission_sheet.dart';

const _weekdayLabels = <int, String>{
  1: 'Pzt',
  2: 'Sal',
  3: 'Çar',
  4: 'Per',
  5: 'Cum',
  6: 'Cmt',
  7: 'Paz',
};

Future<void> showConvertNoteToTaskSheet(BuildContext context, Note note) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _ConvertNoteToTaskSheet(note: note),
  );
}

class _ConvertNoteToTaskSheet extends ConsumerStatefulWidget {
  const _ConvertNoteToTaskSheet({required this.note});

  final Note note;

  @override
  ConsumerState<_ConvertNoteToTaskSheet> createState() =>
      _ConvertNoteToTaskSheetState();
}

class _ConvertNoteToTaskSheetState
    extends ConsumerState<_ConvertNoteToTaskSheet> {
  late final TextEditingController _titleController;
  RepeatType _repeatType = RepeatType.daily;
  final Set<int> _repeatDays = {1, 3, 5};
  String? _reminderTime;
  String? _dueDateKey;
  DateTime? _reminderAt;
  AlertLevel _alertLevel = AlertLevel.standard;

  @override
  void initState() {
    super.initState();
    final content = widget.note.content.trim();
    final initialTitle =
        content.length > 60 ? '${content.substring(0, 57)}...' : content;
    _titleController = TextEditingController(text: initialTitle);
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  String _buildPreview() {
    final source = ref
        .read(sourceRepositoryProvider)
        .getById(widget.note.sourceId);
    final raw = widget.note.content.trim();
    final snippet = raw.length > 80 ? '${raw.substring(0, 77)}...' : raw;
    if (source == null) return snippet;
    return '${source.title}: "$snippet"';
  }

  Future<void> _pickTime() async {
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
    final title = _titleController.text.trim();
    if (title.isEmpty) return;
    if (_repeatType == RepeatType.weekly && _repeatDays.isEmpty) return;

    final todayKey = ref.read(todayKeyProvider);
    final hasReminder = _reminderTime != null || _reminderAt != null;
    final hostContext = rootNavigatorKey.currentContext ?? context;

    ref.read(taskRepositoryProvider).createTask(
          title: title,
          linkedNoteId: widget.note.id,
          linkedNotePreview: _buildPreview(),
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

  @override
  Widget build(BuildContext context) {
    final palette = context.dipnotColors;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, bottomInset + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Nottan Aksiyona Çevir',
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            _buildPreview(),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: palette.textSecondary,
                ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(
              labelText: 'Görev veya alışkanlık başlığı',
            ),
            textInputAction: TextInputAction.done,
          ),
          const SizedBox(height: 14),
          SegmentedButton<RepeatType>(
            segments: const [
              ButtonSegment(value: RepeatType.none, label: Text('Tek Seferlik')),
              ButtonSegment(value: RepeatType.daily, label: Text('Her Gün')),
              ButtonSegment(value: RepeatType.weekly, label: Text('Haftalık')),
            ],
            selected: {_repeatType},
            onSelectionChanged: (values) {
              setState(() => _repeatType = values.first);
            },
          ),
          if (_repeatType == RepeatType.weekly) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              children: _weekdayLabels.entries.map((entry) {
                final selected = _repeatDays.contains(entry.key);
                return FilterChip(
                  label: Text(entry.value),
                  selected: selected,
                  labelStyle: TextStyle(
                    color: selected ? palette.onAccent : palette.textPrimary,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                  onSelected: (value) {
                    setState(() {
                      if (value) {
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
                    tooltip: 'Zamanı temizle',
                  ),
              ],
            ),
          ] else ...[
            const SizedBox(height: 12),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: _pickTime,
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
                    tooltip: 'Saati temizle',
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
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _save,
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
  }
}
