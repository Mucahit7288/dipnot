import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/logical_date.dart';
import '../../domain/models/task.dart';
import '../providers/app_providers.dart';
import 'habit_heatmap_calendar.dart';

const _weekdayChips = <int, String>{
  1: 'Pzt',
  2: 'Sal',
  3: 'Çar',
  4: 'Per',
  5: 'Cum',
  6: 'Cmt',
  7: 'Paz',
};

Future<void> showTaskDetailSheet(BuildContext context, Task task) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _TaskDetailSheet(task: task),
  );
}

class _TaskDetailSheet extends ConsumerStatefulWidget {
  const _TaskDetailSheet({required this.task});

  final Task task;

  @override
  ConsumerState<_TaskDetailSheet> createState() => _TaskDetailSheetState();
}

class _TaskDetailSheetState extends ConsumerState<_TaskDetailSheet> {
  late final TextEditingController _titleController;
  late RepeatType _repeatType;
  late Set<int> _repeatDays;
  String? _reminderTime;
  String? _dueDateKey;
  DateTime? _reminderAt;
  late AlertLevel _alertLevel;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.task.title);
    _repeatType = widget.task.repeatType;
    _repeatDays = widget.task.repeatDays.isNotEmpty
        ? widget.task.repeatDays.toSet()
        : {1, 3, 5};
    _reminderTime = widget.task.reminderTime;
    _dueDateKey = widget.task.dueDateKey;
    _reminderAt = widget.task.reminderAt;
    _alertLevel = widget.task.alertLevel;
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _pickHabitTime() async {
    final initial = _parseTime(_reminderTime) ??
        const TimeOfDay(hour: 21, minute: 0);
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null) return;
    setState(() {
      _reminderTime =
          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    });
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final initial = _dueDateKey != null ? parseDateKey(_dueDateKey!) : now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 3),
    );
    if (picked == null) return;
    setState(() => _dueDateKey = dateKey(picked));
  }

  Future<void> _pickReminderDateTime() async {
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
      _dueDateKey ??= dateKey(date);
    });
  }

  TimeOfDay? _parseTime(String? hhmm) {
    if (hhmm == null || !hhmm.contains(':')) return null;
    final parts = hhmm.split(':');
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return TimeOfDay(hour: h, minute: m);
  }

  void _save() {
    final title = _titleController.text.trim();
    if (title.isEmpty) return;

    final updated = widget.task.copyWith(
      title: title,
      repeatType: _repeatType,
      repeatDays: _repeatType == RepeatType.weekly
          ? (_repeatDays.toList()..sort())
          : const [],
      reminderTime: _repeatType == RepeatType.none ? null : _reminderTime,
      clearReminderTime: _repeatType == RepeatType.none || _reminderTime == null,
      dueDateKey: _repeatType == RepeatType.none ? _dueDateKey : null,
      clearDueDateKey: _repeatType != RepeatType.none || _dueDateKey == null,
      reminderAt: _repeatType == RepeatType.none ? _reminderAt : null,
      clearReminderAt: _repeatType != RepeatType.none || _reminderAt == null,
      alertLevel: _alertLevel,
    );

    ref.read(taskRepositoryProvider).updateTask(updated);
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Görev / alışkanlık güncellendi')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.dipnotColors;
    final todayKey = ref.watch(todayKeyProvider);
    final completions = widget.task.isHabit
        ? ref.watch(taskRepositoryProvider).getCompletions(widget.task.id)
        : const [];
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 4, 20, bottomInset + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.task.isHabit ? 'Alışkanlık Detayı' : 'Görev Detayı',
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          if (widget.task.linkedNotePreview.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: palette.secondarySurface,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                widget.task.linkedNotePreview,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: palette.textSecondary,
                    ),
              ),
            ),
          ],
          if (widget.task.isHabit) ...[
            const SizedBox(height: 14),
            HabitHeatmapCalendar(
              task: widget.task,
              completions: completions.cast(),
              todayKey: todayKey,
            ),
          ],
          const SizedBox(height: 14),
          TextField(
            key: const Key('edit_task_title_field'),
            controller: _titleController,
            decoration: const InputDecoration(labelText: 'Başlık'),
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
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              children: _weekdayChips.entries.map((entry) {
                final selected = _repeatDays.contains(entry.key);
                return FilterChip(
                  label: Text(entry.value),
                  selected: selected,
                  labelStyle: TextStyle(
                    color: selected ? palette.onAccent : palette.textPrimary,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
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
          const SizedBox(height: 12),
          if (_repeatType == RepeatType.none)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: _pickDueDate,
                  icon: const Icon(Icons.calendar_today_outlined, size: 17),
                  label: Text(
                    _dueDateKey == null
                        ? 'Tarih seç'
                        : 'Tarih: $_dueDateKey',
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _pickReminderDateTime,
                  icon: const Icon(Icons.notifications_active_outlined, size: 17),
                  label: Text(
                    _reminderAt == null
                        ? 'Hatırlatıcı kur'
                        : DateFormat('d MMM HH:mm', 'tr_TR').format(_reminderAt!),
                  ),
                ),
                if (_reminderAt != null)
                  IconButton(
                    onPressed: () => setState(() => _reminderAt = null),
                    icon: const Icon(Icons.close, size: 18),
                    tooltip: 'Hatırlatıcıyı kaldır',
                  ),
              ],
            )
          else
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: _pickHabitTime,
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
          const SizedBox(height: 12),
          SegmentedButton<AlertLevel>(
            segments: const [
              ButtonSegment(
                value: AlertLevel.standard,
                icon: Icon(Icons.notifications_none, size: 18),
                label: Text('Standart Bildirim'),
              ),
              ButtonSegment(
                value: AlertLevel.alarm,
                icon: Icon(Icons.alarm, size: 18),
                label: Text('Tam Ekran Alarm'),
              ),
            ],
            selected: {_alertLevel},
            onSelectionChanged: (v) => setState(() => _alertLevel = v.first),
          ),
          const SizedBox(height: 18),
          FilledButton(
            key: const Key('save_edit_task_button'),
            onPressed: _save,
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
  }
}
