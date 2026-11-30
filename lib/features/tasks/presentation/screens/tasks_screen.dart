import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../controllers/tasks_controller.dart';
import '../../data/models/task_model.dart';
import '../widgets/task_detail_sheet.dart';

class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({super.key});

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen> {
  @override
  Widget build(BuildContext context) {
    final statusFilter = ref.watch(taskStatusFilterProvider);
    final priorityFilter = ref.watch(taskPriorityFilterProvider);
    final counts = ref.watch(taskCountsProvider);
    final tasksAsync = ref.watch(tasksProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tasks & Productivity'),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.refreshCw, size: 20),
            tooltip: 'Refresh Tasks',
            onPressed: () => ref.invalidate(tasksProvider),
          ),
        ],
      ),
      body: Column(
        children: [
          // 1. Status Filter Pills with Counts
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                _statusFilterChip('All', 'all', counts.all),
                const SizedBox(width: 8),
                _statusFilterChip('To Do', 'todo', counts.todo),
                const SizedBox(width: 8),
                _statusFilterChip('In Progress', 'in_progress', counts.inProgress),
                const SizedBox(width: 8),
                _statusFilterChip('Completed', 'completed', counts.completed),
              ],
            ),
          ),

          // 2. Priority Filter Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                const Text(
                  'Priority:',
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted, fontWeight: FontWeight.bold),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _priorityFilterChip('All Priorities', 'all'),
                        const SizedBox(width: 6),
                        _priorityFilterChip('Urgent', 'urgent', color: AppColors.error),
                        const SizedBox(width: 6),
                        _priorityFilterChip('High', 'high', color: Colors.orange),
                        const SizedBox(width: 6),
                        _priorityFilterChip('Medium', 'medium', color: Colors.amber),
                        const SizedBox(width: 6),
                        _priorityFilterChip('Low', 'low', color: AppColors.textMuted),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // 3. Task List
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(tasksProvider);
              },
              child: tasksAsync.when(
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: CircularProgressIndicator(),
                  ),
                ),
                error: (err, _) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text('Failed to load tasks: $err'),
                  ),
                ),
                data: (List<TaskModel> tasks) {
                  // Additional local filter check in case backend returns all
                  final filtered = tasks.where((t) {
                    if (statusFilter != 'all' && t.status.toLowerCase() != statusFilter) {
                      return false;
                    }
                    if (priorityFilter != 'all' && t.priority.toLowerCase() != priorityFilter) {
                      return false;
                    }
                    return true;
                  }).toList();

                  if (filtered.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(LucideIcons.checkSquare, size: 48, color: AppColors.textMuted.withValues(alpha: 0.5)),
                          const SizedBox(height: 12),
                          const Text(
                            'No tasks found for the selected filter',
                            style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
                          ),
                          const SizedBox(height: 8),
                          if (statusFilter != 'all' || priorityFilter != 'all')
                            TextButton(
                              onPressed: () {
                                ref.read(taskStatusFilterProvider.notifier).state = 'all';
                                ref.read(taskPriorityFilterProvider.notifier).state = 'all';
                              },
                              child: const Text('Clear Filters'),
                            ),
                        ],
                      ),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: filtered.length,
                    separatorBuilder: (ctx, i) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final task = filtered[index];
                      return _TaskCard(task: task);
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusFilterChip(String label, String value, int count) {
    final isSelected = ref.watch(taskStatusFilterProvider) == value;
    final displayLabel = count > 0 ? '$label ($count)' : label;

    return ChoiceChip(
      label: Text(displayLabel),
      selected: isSelected,
      onSelected: (val) {
        if (val) {
          ref.read(taskStatusFilterProvider.notifier).state = value;
        }
      },
      selectedColor: AppColors.primary,
      backgroundColor: AppColors.surface,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : AppColors.textSecondary,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
        fontSize: 12,
      ),
    );
  }

  Widget _priorityFilterChip(String label, String value, {Color? color}) {
    final isSelected = ref.watch(taskPriorityFilterProvider) == value;

    return FilterChip(
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (color != null) ...[
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(shape: BoxShape.circle, color: color),
            ),
            const SizedBox(width: 6),
          ],
          Text(label),
        ],
      ),
      selected: isSelected,
      onSelected: (val) {
        ref.read(taskPriorityFilterProvider.notifier).state = val ? value : 'all';
      },
      selectedColor: (color ?? AppColors.primary).withValues(alpha: 0.2),
      backgroundColor: AppColors.background,
      side: BorderSide(color: isSelected ? (color ?? AppColors.primary) : AppColors.border),
      labelStyle: TextStyle(
        color: isSelected ? (color ?? AppColors.primary) : AppColors.textSecondary,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        fontSize: 11,
      ),
    );
  }
}

class _TaskCard extends ConsumerWidget {
  final TaskModel task;
  const _TaskCard({required this.task});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isCompleted = task.status == 'completed';
    final completedSubtasks = task.subtasks.where((s) => s.isCompleted).length;
    final totalSubtasks = task.subtasks.length;

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        TaskDetailSheet.show(context, task);
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status & Priority Badges Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: _getStatusColor(task.status).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        task.status.replaceAll('_', ' ').toUpperCase(),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: _getStatusColor(task.status),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                      decoration: BoxDecoration(
                        color: _getPriorityColor(task.priority).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        children: [
                          Icon(LucideIcons.flag, size: 9, color: _getPriorityColor(task.priority)),
                          const SizedBox(width: 3),
                          Text(
                            task.priority.toUpperCase(),
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: _getPriorityColor(task.priority),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                PopupMenuButton<String>(
                  icon: const Icon(LucideIcons.moreHorizontal, size: 18, color: AppColors.textMuted),
                  tooltip: 'Update Status',
                  onSelected: (val) async {
                    final ok = await TaskActionHelper.updateStatus(task.id, val);
                    if (ok) ref.invalidate(tasksProvider);
                  },
                  itemBuilder: (ctx) => [
                    const PopupMenuItem(value: 'todo', child: Text('Move to To Do')),
                    const PopupMenuItem(value: 'in_progress', child: Text('Mark In Progress')),
                    const PopupMenuItem(value: 'completed', child: Text('Mark Completed')),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Title
            Text(
              task.title,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                decoration: isCompleted ? TextDecoration.lineThrough : null,
                color: isCompleted ? AppColors.textMuted : AppColors.textPrimary,
              ),
            ),
            if (task.description != null && task.description!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                task.description!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ],
            const SizedBox(height: 12),

            // Checklist subtasks summary
            if (totalSubtasks > 0) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(LucideIcons.checkCircle2, size: 12, color: AppColors.textMuted),
                      const SizedBox(width: 4),
                      Text(
                        '$completedSubtasks of $totalSubtasks subtasks',
                        style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                      ),
                    ],
                  ),
                  Text(
                    '${((completedSubtasks / totalSubtasks) * 100).toInt()}%',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primary),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: completedSubtasks / totalSubtasks,
                  minHeight: 4,
                  backgroundColor: AppColors.background,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    completedSubtasks == totalSubtasks ? AppColors.success : AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],

            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: 10),

            // Footer: Due date & Quick Done Button
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(LucideIcons.calendar, size: 13, color: AppColors.textMuted),
                    const SizedBox(width: 4),
                    Text(
                      task.dueDate ?? 'No deadline',
                      style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                    ),
                  ],
                ),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: () async {
                    final nextStatus = isCompleted ? 'in_progress' : 'completed';
                    final ok = await TaskActionHelper.updateStatus(task.id, nextStatus);
                    if (ok) ref.invalidate(tasksProvider);
                  },
                  icon: Icon(
                    isCompleted ? LucideIcons.rotateCcw : LucideIcons.check,
                    size: 14,
                    color: isCompleted ? AppColors.warning : AppColors.success,
                  ),
                  label: Text(
                    isCompleted ? 'Reopen' : 'Mark Done',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: isCompleted ? AppColors.warning : AppColors.success,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return AppColors.success;
      case 'in_progress':
        return AppColors.warning;
      case 'todo':
      default:
        return AppColors.info;
    }
  }

  Color _getPriorityColor(String priority) {
    switch (priority.toLowerCase()) {
      case 'urgent':
        return AppColors.error;
      case 'high':
        return Colors.orange;
      case 'medium':
        return Colors.amber;
      case 'low':
      default:
        return AppColors.textMuted;
    }
  }
}
