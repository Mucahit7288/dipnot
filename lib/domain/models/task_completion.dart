import 'package:flutter/foundation.dart';

@immutable
class TaskCompletion {
  const TaskCompletion({
    required this.taskId,
    required this.dateKey,
    required this.completedAt,
  });

  final String taskId;
  final String dateKey;
  final DateTime completedAt;

  Map<String, dynamic> toJson() => {
        'taskId': taskId,
        'dateKey': dateKey,
        'completedAt': completedAt.toIso8601String(),
      };

  factory TaskCompletion.fromJson(Map<String, dynamic> json) {
    return TaskCompletion(
      taskId: json['taskId'] as String? ?? '',
      dateKey: json['dateKey'] as String? ?? '',
      completedAt: DateTime.tryParse(json['completedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
