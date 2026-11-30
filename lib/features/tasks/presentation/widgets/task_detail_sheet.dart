import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/models/task_model.dart';
import '../controllers/tasks_controller.dart';

class TaskDetailSheet extends ConsumerStatefulWidget {
  final TaskModel initialTask;

  const TaskDetailSheet({super.key, required this.initialTask});

  static Future<void> show(BuildContext context, TaskModel task) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TaskDetailSheet(initialTask: task),
    );
  }

  @override
  ConsumerState<TaskDetailSheet> createState() => _TaskDetailSheetState();
}

class _TaskDetailSheetState extends ConsumerState<TaskDetailSheet> {
  late TaskModel _task;
  bool _isUpdating = false;

  @override
  void initState() {
    super.initState();
    _task = widget.initialTask;
  }

  Future<void> _updateStatus(String newStatus) async {
    setState(() => _isUpdating = true);
    final ok = await TaskActionHelper.updateStatus(_task.id, newStatus);
    if (mounted) {
      setState(() {
        _isUpdating = false;
        if (ok) {
          _task = TaskModel(
            id: _task.id,
            title: _task.title,
            description: _task.description,
            status: newStatus,
            priority: _task.priority,
            dueDate: _task.dueDate,
            project: _task.project,
            progress: _task.progress,
            subtasks: _task.subtasks,
          );
        }
      });
      ref.invalidate(tasksProvider);
      ref.invalidate(taskDetailProvider(_task.id));
    }
  }

  Future<void> _toggleSubtask(SubtaskModel subtask) async {
    final nextState = !subtask.isCompleted;
    // Optimistic UI update
    setState(() {
      final updatedSubtasks = _task.subtasks.map((s) {
        if (s.id == subtask.id) {
          return s.copyWith(isCompleted: nextState);
        }
        return s;
      }).toList();
      _task = TaskModel(
        id: _task.id,
        title: _task.title,
        description: _task.description,
        status: _task.status,
        priority: _task.priority,
        dueDate: _task.dueDate,
        project: _task.project,
        progress: _task.progress,
        subtasks: updatedSubtasks,
      );
    });

    final ok = await TaskActionHelper.toggleSubtask(_task.id, subtask.id);
    if (!ok && mounted) {
      // Revert if API failed
      setState(() {
        final reverted = _task.subtasks.map((s) {
          if (s.id == subtask.id) {
            return s.copyWith(isCompleted: !nextState);
          }
          return s;
        }).toList();
        _task = TaskModel(
          id: _task.id,
          title: _task.title,
          description: _task.description,
          status: _task.status,
          priority: _task.priority,
          dueDate: _task.dueDate,
          project: _task.project,
          progress: _task.progress,
          subtasks: reverted,
        );
      });
    } else {
      ref.invalidate(tasksProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Also listen to fresh detail if loaded
    final detailAsync = ref.watch(taskDetailProvider(_task.id));
    final currentTask = detailAsync.value ?? _task;

    final completedCount = currentTask.subtasks.where((s) => s.isCompleted).length;
    final totalCount = currentTask.subtasks.length;
    final progressPercent = totalCount > 0 ? (completedCount / totalCount) : 0.0;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag Handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Header: Status Badge & Priority Badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: _getStatusColor(currentTask.status).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      currentTask.status.replaceAll('_', ' ').toUpperCase(),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: _getStatusColor(currentTask.status),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: _getPriorityColor(currentTask.priority).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(LucideIcons.flag, size: 10, color: _getPriorityColor(currentTask.priority)),
                        const SizedBox(width: 4),
                        Text(
                          currentTask.priority.toUpperCase(),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: _getPriorityColor(currentTask.priority),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              PopupMenuButton<String>(
                icon: const Icon(LucideIcons.moreVertical, size: 20),
                tooltip: 'Change Status',
                onSelected: (val) => _updateStatus(val),
                itemBuilder: (ctx) => [
                  const PopupMenuItem(value: 'todo', child: Text('Mark as To Do')),
                  const PopupMenuItem(value: 'in_progress', child: Text('Mark as In Progress')),
                  const PopupMenuItem(value: 'completed', child: Text('Mark as Completed')),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Title
          Text(
            currentTask.title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          if (currentTask.project != null && currentTask.project!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Project: ${currentTask.project}',
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
          ],
          const SizedBox(height: 12),

          // Due Date Row
          if (currentTask.dueDate != null)
            Row(
              children: [
                const Icon(LucideIcons.calendar, size: 14, color: AppColors.textMuted),
                const SizedBox(width: 6),
                Text(
                  'Due: ${currentTask.dueDate}',
                  style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
              ],
            ),

          // Description
          if (currentTask.description != null && currentTask.description!.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text(
              'Description',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textMuted),
            ),
            const SizedBox(height: 6),
            Text(
              currentTask.description!,
              style: const TextStyle(fontSize: 14, color: AppColors.textPrimary, height: 1.4),
            ),
          ],

          const Divider(height: 28, color: AppColors.border),

          // Checklist Subtasks Section
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Checklist Subtasks',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
              if (totalCount > 0)
                Text(
                  '$completedCount of $totalCount completed',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
            ],
          ),
          if (totalCount > 0) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progressPercent,
                minHeight: 6,
                backgroundColor: AppColors.background,
                valueColor: AlwaysStoppedAnimation<Color>(
                  progressPercent == 1.0 ? AppColors.success : AppColors.primary,
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),

          // Subtasks List
          Expanded(
            child: currentTask.subtasks.isEmpty
                ? const Center(
                    child: Text(
                      'No checklist items for this task.',
                      style: TextStyle(fontSize: 13, color: AppColors.textMuted),
                    ),
                  )
                : ListView.separated(
                    itemCount: currentTask.subtasks.length,
                    separatorBuilder: (_, _) => const Divider(height: 1, color: AppColors.border),
                    itemBuilder: (ctx, idx) {
                      final sub = currentTask.subtasks[idx];
                      return CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: sub.isCompleted,
                        onChanged: (_) => _toggleSubtask(sub),
                        activeColor: AppColors.success,
                        title: Text(
                          sub.title,
                          style: TextStyle(
                            fontSize: 14,
                            decoration: sub.isCompleted ? TextDecoration.lineThrough : null,
                            color: sub.isCompleted ? AppColors.textMuted : AppColors.textPrimary,
                          ),
                        ),
                      );
                    },
                  ),
          ),

          // Action Buttons: Quick Status Buttons
          const SizedBox(height: 12),
          Row(
            children: [
              if (currentTask.status != 'in_progress')
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: _isUpdating ? null : () => _updateStatus('in_progress'),
                    icon: const Icon(LucideIcons.play, size: 14),
                    label: const Text('Start Task'),
                  ),
                ),
              if (currentTask.status != 'in_progress' && currentTask.status != 'completed')
                const SizedBox(width: 8),
              if (currentTask.status != 'completed')
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: _isUpdating ? null : () => _updateStatus('completed'),
                    icon: const Icon(LucideIcons.checkCheck, size: 16),
                    label: const Text('Complete Task'),
                  ),
                )
              else
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: _isUpdating ? null : () => _updateStatus('todo'),
                    icon: const Icon(LucideIcons.rotateCcw, size: 14),
                    label: const Text('Reopen Task'),
                  ),
                ),
            ],
          ),
        ],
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
