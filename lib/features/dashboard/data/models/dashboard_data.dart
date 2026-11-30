class DashboardData {
  final String greeting;
  final String date;
  final int completedTasks;
  final int totalTasks;
  final int inProgressTasks;
  final int overdueTasks;
  final List<dynamic> todayTasks;

  DashboardData({
    required this.greeting,
    required this.date,
    required this.completedTasks,
    required this.totalTasks,
    required this.inProgressTasks,
    required this.overdueTasks,
    required this.todayTasks,
  });

  factory DashboardData.fromJson(Map<String, dynamic> json) {
    final progress = json['progress'] as Map<String, dynamic>? ?? {};
    final metrics = json['metrics'] as Map<String, dynamic>? ?? {};
    return DashboardData(
      greeting: json['greeting'] ?? 'Welcome',
      date: json['date'] ?? '',
      completedTasks: progress['completed'] ?? 0,
      totalTasks: progress['total'] ?? 0,
      inProgressTasks: metrics['in_progress_tasks'] ?? 0,
      overdueTasks: metrics['overdue_tasks'] ?? 0,
      todayTasks: json['today_tasks'] as List<dynamic>? ?? [],
    );
  }
}

