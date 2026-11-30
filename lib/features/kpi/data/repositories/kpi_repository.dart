import 'package:dio/dio.dart';
import '../../../../core/api/api_client.dart';
import '../../../../core/api/api_endpoints.dart';
import '../models/kpi_summary_model.dart';
import '../models/kpi_task_model.dart';

class KpiRepository {
  final Dio _dio = ApiClient().dio;

  /// Fetch KPI performance summary & scorecard
  Future<KpiSummaryModel?> getMySummary({String? period}) async {
    try {
      final response = await _dio.get(
        ApiEndpoints.kpiMySummary,
        queryParameters: period != null ? {'period': period} : null,
      );

      final data = response.data;
      if (data is Map && data['success'] == true && data['data'] != null) {
        return KpiSummaryModel.fromJson(Map<String, dynamic>.from(data['data'] as Map));
      }
      return null;
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      rethrow;
    }
  }

  /// Fetch KPI tasks assigned to employee
  Future<List<KpiTaskModel>> getMyTasks({
    String? status,
    String? period,
    String? priority,
  }) async {
    try {
      final queryParams = <String, dynamic>{};
      if (status != null && status != 'all') queryParams['status'] = status;
      if (period != null) queryParams['period'] = period;
      if (priority != null && priority != 'all') queryParams['priority'] = priority;

      final response = await _dio.get(
        ApiEndpoints.kpiMyTasks,
        queryParameters: queryParams.isNotEmpty ? queryParams : null,
      );

      final data = response.data;
      if (data is Map && data['success'] == true) {
        final innerData = data['data'];
        List? taskList;
        if (innerData is Map) {
          taskList = innerData['tasks'] as List?;
        } else if (innerData is List) {
          taskList = innerData;
        }

        if (taskList != null) {
          return taskList
              .map((e) => KpiTaskModel.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList();
        }
      }
      return [];
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return [];
      rethrow;
    }
  }

  /// Fetch details of a specific KPI task
  Future<KpiTaskModel?> getTaskDetail(int id) async {
    try {
      final response = await _dio.get(ApiEndpoints.kpiTaskDetail(id));
      final data = response.data;
      if (data is Map && data['success'] == true && data['data'] != null) {
        return KpiTaskModel.fromJson(Map<String, dynamic>.from(data['data'] as Map));
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Update task progress percentage and status
  Future<bool> updateTaskProgress(
    int id, {
    required int progressPercentage,
    String? notes,
    String? status,
  }) async {
    final payload = <String, dynamic>{
      'progress_percentage': progressPercentage,
    };
    if (notes != null && notes.isNotEmpty) payload['notes'] = notes;
    if (status != null) payload['status'] = status;

    final response = await _dio.post(
      ApiEndpoints.kpiUpdateProgress(id),
      data: payload,
    );

    return response.statusCode == 200;
  }
}
