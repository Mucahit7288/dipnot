import '../models/task.dart';
import '../models/task_completion.dart';

abstract interface class TaskRepository {
  List<Task> getDueTasks(String todayKey);
  List<Task> getAllActiveTasks();
  List<Task> getTasksForNote(String noteId);
  Task? getById(String taskId);
  List<TaskCompletion> getCompletions(String taskId, {int days = 60});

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

  void updateTask(Task task);
  Task toggleTaskCompletion(String taskId, String todayKey);
  void deleteTask(String taskId);
}
