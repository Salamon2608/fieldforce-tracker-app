import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_client.dart';
import '../../../../core/api/api_endpoints.dart';
import '../../data/models/leave_models.dart';

final leaveBalancesProvider = FutureProvider.autoDispose<List<LeaveBalance>>((ref) async {
  try {
    final dio = ApiClient().dio;
    final res = await dio.get(ApiEndpoints.leaveBalances);
    if (res.data['success'] == true) {
      final list = res.data['data'] as List<dynamic>? ?? [];
      return list.map((e) => LeaveBalance.fromJson(e as Map<String, dynamic>)).toList();
    }
  } catch (e) {
    // Graceful fallback if backend leave balance calculation encounters an error
    return [];
  }
  return [];
});

final myLeaveRequestsProvider = FutureProvider.autoDispose<List<dynamic>>((ref) async {
  try {
    final dio = ApiClient().dio;
    final res = await dio.get(ApiEndpoints.myLeaveRequests);
    if (res.data['success'] == true) {
      final data = res.data['data'];
      if (data is List) return data;
      if (data is Map && data.containsKey('data')) return data['data'] as List<dynamic>;
    }
  } catch (_) {
    return [];
  }
  return [];
});

class LeaveActionHelper {
  static Future<bool> applyLeave({
    required int leaveTypeId,
    required String startDate,
    required String endDate,
    required String reason,
  }) async {
    try {
      final dio = ApiClient().dio;
      final res = await dio.post(
        ApiEndpoints.applyLeave,
        data: {
          'leave_type_id': leaveTypeId,
          'start_date': startDate,
          'end_date': endDate,
          'reason': reason,
        },
      );
      return res.data['success'] == true;
    } catch (_) {
      return false;
    }
  }
}
