class SubtaskModel {
  final int id;
  final int taskId;
  final String title;
  final bool isCompleted;

  const SubtaskModel({
    required this.id,
    required this.taskId,
    required this.title,
    required this.isCompleted,
  });

  factory SubtaskModel.fromJson(Map<String, dynamic> json) {
    return SubtaskModel(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      taskId: json['task_id'] is int ? json['task_id'] : int.tryParse(json['task_id']?.toString() ?? '0') ?? 0,
      title: json['title']?.toString() ?? json['name']?.toString() ?? 'Subtask',
      isCompleted: json['is_completed'] == true ||
          json['completed'] == true ||
          json['status']?.toString().toLowerCase() == 'completed',
    );
  }

  SubtaskModel copyWith({bool? isCompleted}) {
    return SubtaskModel(
      id: id,
      taskId: taskId,
      title: title,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }
}

class TaskCounts {
  final int all;
  final int todo;
  final int inProgress;
  final int completed;

  const TaskCounts({
    this.all = 0,
    this.todo = 0,
    this.inProgress = 0,
    this.completed = 0,
  });

  factory TaskCounts.fromJson(Map<String, dynamic> json) {
    return TaskCounts(
      all: json['all'] is int ? json['all'] : int.tryParse(json['all']?.toString() ?? '0') ?? 0,
      todo: json['todo'] is int ? json['todo'] : int.tryParse(json['todo']?.toString() ?? '0') ?? 0,
      inProgress: json['in_progress'] is int
          ? json['in_progress']
          : int.tryParse(json['in_progress']?.toString() ?? '0') ?? 0,
      completed: json['completed'] is int
          ? json['completed']
          : int.tryParse(json['completed']?.toString() ?? '0') ?? 0,
    );
  }
}

class TaskModel {
  final int id;
  final String title;
  final String? description;
  final String status;
  final String priority;
  final String? dueDate;
  final String? project;
  final int progress;
  final List<SubtaskModel> subtasks;

  const TaskModel({
    required this.id,
    required this.title,
    this.description,
    required this.status,
    this.priority = 'medium',
    this.dueDate,
    this.project,
    this.progress = 0,
    this.subtasks = const [],
  });

  factory TaskModel.fromJson(Map<String, dynamic> json) {
    final rawSubtasks = json['subtasks'] as List<dynamic>? ??
        json['checklist'] as List<dynamic>? ??
        [];

    return TaskModel(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      title: json['title']?.toString() ?? json['name']?.toString() ?? 'Task',
      description: json['description']?.toString(),
      status: json['status']?.toString().toLowerCase() ?? 'todo',
      priority: json['priority']?.toString().toLowerCase() ?? 'medium',
      dueDate: json['due_date']?.toString(),
      project: json['project'] is Map
          ? (json['project'] as Map)['name']?.toString()
          : json['project']?.toString(),
      progress: json['progress'] is int
          ? json['progress']
          : int.tryParse(json['progress']?.toString() ?? '0') ?? 0,
      subtasks: rawSubtasks
          .map((e) => SubtaskModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
