import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_client.dart';
import '../../../../core/api/api_endpoints.dart';
import '../../data/models/task_model.dart';

final taskStatusFilterProvider = StateProvider.autoDispose<String>((ref) => 'all');
final taskPriorityFilterProvider = StateProvider.autoDispose<String>((ref) => 'all');
final taskCountsProvider = StateProvider.autoDispose<TaskCounts>((ref) => const TaskCounts());

final tasksProvider = FutureProvider.autoDispose<List<TaskModel>>((ref) async {
  final status = ref.watch(taskStatusFilterProvider);
  final priority = ref.watch(taskPriorityFilterProvider);

  try {
    final dio = ApiClient().dio;
    final res = await dio.get(
      ApiEndpoints.myTasksWithFilters(
        status: status != 'all' ? status : null,
        priority: priority != 'all' ? priority : null,
      ),
    );

    if (res.data is Map && res.data['success'] == true) {
      final rawData = res.data['data'];
      List<dynamic> list = [];

      if (rawData is List) {
        list = rawData;
      } else if (rawData is Map) {
        if (rawData['counts'] is Map) {
          ref.read(taskCountsProvider.notifier).state =
              TaskCounts.fromJson(rawData['counts'] as Map<String, dynamic>);
        }
        if (rawData['tasks'] is List) {
          list = rawData['tasks'];
        } else if (rawData['data'] is List) {
          list = rawData['data'];
        }
      }

      return list.map((e) => TaskModel.fromJson(e as Map<String, dynamic>)).toList();
    }
  } catch (_) {}
  return [];
});

final taskDetailProvider =
    FutureProvider.autoDispose.family<TaskModel?, int>((ref, taskId) async {
  try {
    final dio = ApiClient().dio;
    final res = await dio.get(ApiEndpoints.taskDetail(taskId));

    if (res.data is Map && res.data['success'] == true && res.data['data'] != null) {
      return TaskModel.fromJson(res.data['data'] as Map<String, dynamic>);
    }
  } catch (_) {}
  return null;
});

class TaskActionHelper {
  static Future<bool> updateStatus(int taskId, String status) async {
    try {
      final dio = ApiClient().dio;
      final res = await dio.post(
        ApiEndpoints.updateTaskStatus(taskId),
        data: {'status': status},
      );
      return res.data is Map && res.data['success'] == true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> toggleSubtask(int taskId, int subtaskId) async {
    try {
      final dio = ApiClient().dio;
      final res = await dio.post(ApiEndpoints.toggleSubtask(taskId, subtaskId));
      return res.data is Map && res.data['success'] == true;
    } catch (_) {
      return false;
    }
  }
}
