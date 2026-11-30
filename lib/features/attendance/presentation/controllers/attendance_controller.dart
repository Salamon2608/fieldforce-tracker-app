import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_client.dart';
import '../../../../core/api/api_endpoints.dart';
import '../../../../core/utils/location_service.dart';
import '../../data/models/attendance_models.dart';

class AttendanceNotifier extends StateNotifier<AsyncValue<AttendanceToday>> {
  final Ref _ref;

  AttendanceNotifier(this._ref) : super(const AsyncValue.loading()) {
    fetchTodayStatus();
  }

  Future<void> fetchTodayStatus() async {
    try {
      final dio = ApiClient().dio;
      final response = await dio.get(ApiEndpoints.attendanceToday);
      if (response.data['success'] == true && response.data['data'] != null) {
        state = AsyncValue.data(AttendanceToday.fromJson(response.data['data']));
      } else {
        state = AsyncValue.error('Could not fetch attendance status', StackTrace.current);
      }
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<bool> clockIn({
    String? note,
    String? address,
    String? selfieBase64,
  }) async {
    try {
      final pos = await LocationService.getCurrentPosition();
      final dio = ApiClient().dio;
      final payload = <String, dynamic>{
        'device_type': 'mobile',
        'gps_lat': pos?.latitude ?? 0.0,
        'gps_lng': pos?.longitude ?? 0.0,
        'latitude': pos?.latitude ?? 0.0,
        'longitude': pos?.longitude ?? 0.0,
        'accuracy': pos?.accuracy ?? 10,
        'address': address ?? 'Mobile Punch Location',
        if (note != null && note.isNotEmpty) 'note': note,
        if (note != null && note.isNotEmpty) 'notes': note,
        if (selfieBase64 != null && selfieBase64.isNotEmpty) 'selfie_base64': selfieBase64,
      };

      final res = await dio.post(ApiEndpoints.clockIn, data: payload);
      if (res.data is Map && res.data['success'] == true) {
        await fetchTodayStatus();
        _ref.invalidate(attendanceMonthlySummaryProvider);
        _ref.invalidate(attendanceHistoryProvider);
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> clockOut({
    String? note,
    String? address,
    String? selfieBase64,
  }) async {
    try {
      final pos = await LocationService.getCurrentPosition();
      final dio = ApiClient().dio;
      final payload = <String, dynamic>{
        'device_type': 'mobile',
        'gps_lat': pos?.latitude ?? 0.0,
        'gps_lng': pos?.longitude ?? 0.0,
        'latitude': pos?.latitude ?? 0.0,
        'longitude': pos?.longitude ?? 0.0,
        'accuracy': pos?.accuracy ?? 10,
        'address': address ?? 'Mobile Punch Location',
        if (note != null && note.isNotEmpty) 'note': note,
        if (note != null && note.isNotEmpty) 'notes': note,
        if (selfieBase64 != null && selfieBase64.isNotEmpty) 'selfie_base64': selfieBase64,
      };

      final res = await dio.post(ApiEndpoints.clockOut, data: payload);
      if (res.data is Map && res.data['success'] == true) {
        await fetchTodayStatus();
        _ref.invalidate(attendanceMonthlySummaryProvider);
        _ref.invalidate(attendanceHistoryProvider);
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }
}

final attendanceProvider =
    StateNotifierProvider<AttendanceNotifier, AsyncValue<AttendanceToday>>((ref) {
  return AttendanceNotifier(ref);
});

/// Filter State for Attendance History & Metrics
class AttendanceFilter {
  final int month;
  final int year;

  const AttendanceFilter({required this.month, required this.year});

  AttendanceFilter copyWith({int? month, int? year}) {
    return AttendanceFilter(
      month: month ?? this.month,
      year: year ?? this.year,
    );
  }
}

final attendanceFilterProvider = StateProvider<AttendanceFilter>((ref) {
  final now = DateTime.now();
  return AttendanceFilter(month: now.month, year: now.year);
});

/// Monthly Summary Metrics Provider
final attendanceMonthlySummaryProvider =
    FutureProvider.autoDispose<AttendanceMonthlySummary?>((ref) async {
  final filter = ref.watch(attendanceFilterProvider);
  try {
    final dio = ApiClient().dio;
    final res = await dio.get(
      ApiEndpoints.attendanceMonthlySummary,
      queryParameters: {
        'month': filter.month,
        'year': filter.year,
      },
    );

    if (res.data is Map && res.data['success'] == true && res.data['data'] != null) {
      return AttendanceMonthlySummary.fromJson(res.data['data']);
    }
  } catch (_) {}
  return null;
});

/// History Logs Provider (Day by day)
final attendanceHistoryProvider =
    FutureProvider.autoDispose<List<AttendanceHistoryLog>>((ref) async {
  final filter = ref.watch(attendanceFilterProvider);
  try {
    final dio = ApiClient().dio;
    final res = await dio.get(
      ApiEndpoints.attendanceHistory,
      queryParameters: {
        'month': filter.month,
        'year': filter.year,
        'page': 1,
        'per_page': 31,
      },
    );

    if (res.data is Map && res.data['success'] == true) {
      final data = res.data['data'];
      List<dynamic> logs = [];
      if (data is Map && data.containsKey('logs')) {
        logs = data['logs'] as List<dynamic>? ?? [];
      } else if (data is List) {
        logs = data;
      }

      return logs
          .map((item) => AttendanceHistoryLog.fromJson(item as Map<String, dynamic>))
          .toList();
    }
  } catch (_) {}
  return [];
});

/// Manager Pending Approvals Provider
final attendanceApprovalsProvider =
    FutureProvider.autoDispose<List<AttendanceApprovalItem>>((ref) async {
  try {
    final dio = ApiClient().dio;
    final res = await dio.get(ApiEndpoints.attendanceApprovals);

    if (res.data is Map && res.data['success'] == true) {
      final data = res.data['data'];
      List<dynamic> list = [];
      if (data is Map && data.containsKey('data')) {
        list = data['data'] as List<dynamic>? ?? [];
      } else if (data is List) {
        list = data;
      }

      return list
          .map((item) => AttendanceApprovalItem.fromJson(item as Map<String, dynamic>))
          .toList();
    }
  } catch (_) {}
  return [];
});

/// Approval Actions Helper
class AttendanceApprovalService {
  static Future<bool> approvePunch(int id, {String? comment}) async {
    try {
      final dio = ApiClient().dio;
      final res = await dio.post(
        ApiEndpoints.approveAttendance(id),
        data: {
          'comment': comment ?? 'Approved via GoldenEye Mobile',
        },
      );
      return res.data is Map && res.data['success'] == true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> rejectPunch(int id, {required String reason}) async {
    try {
      final dio = ApiClient().dio;
      final res = await dio.post(
        ApiEndpoints.rejectAttendance(id),
        data: {
          'reason': reason,
        },
      );
      return res.data is Map && res.data['success'] == true;
    } catch (_) {
      return false;
    }
  }
}

/// Selected Date Filter for Daily Attendance Logs / Roster (YYYY-MM-DD)
final attendanceRosterDateProvider = StateProvider.autoDispose<String>((ref) {
  final now = DateTime.now();
  final y = now.year.toString().padLeft(4, '0');
  final m = now.month.toString().padLeft(2, '0');
  final d = now.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
});

/// Daily Attendance Logs / Roster Provider (GET /api/v1/attendance?date=YYYY-MM-DD)
final attendanceDailyRosterProvider =
    FutureProvider.autoDispose<List<AttendanceRosterItem>>((ref) async {
  final date = ref.watch(attendanceRosterDateProvider);
  try {
    final dio = ApiClient().dio;
    final res = await dio.get(
      ApiEndpoints.attendanceDailyLogs(date),
    );

    if (res.data is Map) {
      final dynamic rawList = res.data['data'];
      if (rawList is List) {
        return rawList
            .map((e) => AttendanceRosterItem.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    }
  } catch (_) {}
  return [];
});

/// Monthly Analytical Report Provider (GET /api/v1/attendance/report?month=M&year=Y)
final attendanceMonthlyReportProvider =
    FutureProvider.autoDispose<AttendanceMonthlyReportData?>((ref) async {
  final filter = ref.watch(attendanceFilterProvider);
  try {
    final dio = ApiClient().dio;
    final res = await dio.get(
      ApiEndpoints.attendanceMonthlyReport(
        month: filter.month,
        year: filter.year,
      ),
    );

    if (res.data is Map && res.data['success'] == true && res.data['data'] != null) {
      final map = res.data['data'] as Map<String, dynamic>;
      return AttendanceMonthlyReportData.fromJson(map);
    }
  } catch (_) {}
  return null;
});

/// Quarterly Attendance Report Provider (GET /api/v1/attendance/report/quarterly)
final attendanceQuarterlyReportProvider =
    FutureProvider.autoDispose<AttendanceQuarterlyReportData?>((ref) async {
  try {
    final dio = ApiClient().dio;
    final res = await dio.get(
      ApiEndpoints.attendanceQuarterlyReport,
    );

    if (res.data is Map && res.data['success'] == true && res.data['data'] != null) {
      final map = res.data['data'] as Map<String, dynamic>;
      return AttendanceQuarterlyReportData.fromJson(map);
    }
  } catch (_) {}
  return null;
});
