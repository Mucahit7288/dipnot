import '../models/task.dart';

abstract interface class TaskRepository {
  List<Task> getDueTasks(String todayKey);
  List<Task> getAllActiveTasks();
  Task? getById(String taskId);

  Task createTask({
    required String title,
    String? linkedNoteId,
    String linkedNotePreview = '',
    RepeatType repeatType = RepeatType.none,
    List<int> repeatDays = const [],
    String? reminderTime,
    String? dueDateKey,
    DateTime? reminderAt,
    AlertLevel alertLevel = AlertLevel.standard,
  });

  Task toggleTaskCompletion(String taskId, String todayKey);
  void deleteTask(String taskId);
}
