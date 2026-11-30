import '../storage/secure_storage_service.dart';

class ApiEndpoints {
  // Central Domain for Zero-Subdomain Universal Mobile Login
  static const String centralBaseUrl = 'https://flexiq.work/api/v1';
  static const String universalMobileLogin = 'https://flexiq.work/api/central/mobile/login';
  static const String universalLogin = '$centralBaseUrl/universal-login';

  // Dynamic Workspace Base URL (routes to employee's active company workspace)
  static String get baseUrl => SecureStorageService.currentBaseUrl;

  // Auth & Session
  static String get login => '$baseUrl/login';
  static String get logout => '$baseUrl/logout';
  static String get navigation => '$baseUrl/navigation';
  static String get profile => '$baseUrl/profile';
  static String get updatePassword => '$baseUrl/profile/password';
  static String get updateAvatar => '$baseUrl/profile/avatar';
  static String get registerDeviceToken => '$baseUrl/profile/device-token';

  // Dashboard
  static String get dashboardSummary => '$baseUrl/dashboard/summary';

  // Attendance & HR Reports
  static String get attendanceToday => '$baseUrl/attendance/today';
  static String get clockIn => '$baseUrl/attendance/clock-in';
  static String get clockOut => '$baseUrl/attendance/clock-out';
  static String get attendanceHistory => '$baseUrl/attendance/my-history';
  static String get attendanceMonthlySummary => '$baseUrl/attendance/monthly-summary';
  static String get attendanceApprovals => '$baseUrl/attendance/approvals';
  static String approveAttendance(int id) => '$baseUrl/attendance/approvals/$id/approve';
  static String rejectAttendance(int id) => '$baseUrl/attendance/approvals/$id/reject';
  static String attendanceDailyLogs([String? date]) =>
      date != null ? '$baseUrl/attendance?date=$date' : '$baseUrl/attendance';
  static String attendanceMonthlyReport({required int month, required int year, int? employeeId}) =>
      '$baseUrl/attendance/report?month=$month&year=$year${employeeId != null ? '&employee_id=$employeeId' : ''}';
  static String get attendanceQuarterlyReport => '$baseUrl/attendance/report/quarterly';

  // Tasks & Checklist
  static String myTasksWithFilters({String? status, String? priority}) {
    final params = <String>[];
    if (status != null && status != 'all') params.add('status=$status');
    if (priority != null && priority != 'all') params.add('priority=$priority');
    final query = params.isNotEmpty ? '?${params.join('&')}' : '';
    return '$baseUrl/tasks/my-tasks$query';
  }
  static String get myTasks => '$baseUrl/tasks/my-tasks';
  static String taskDetail(int id) => '$baseUrl/tasks/$id';
  static String updateTaskStatus(int id) => '$baseUrl/tasks/$id/status';
  static String toggleSubtask(int taskId, int subtaskId) =>
      '$baseUrl/tasks/$taskId/subtasks/$subtaskId/toggle';

  // Live GPS Tracking & Field Timeline
  static String get trackingPing => '$baseUrl/tracking/ping';
  static String get trackingBatchPing => '$baseUrl/tracking/batch-ping';
  static String get trackingMyStatus => '$baseUrl/tracking/my-status';
  static String trackingFleetOverview({int? branchId, String? status}) {
    final params = <String>[];
    if (branchId != null) params.add('branch_id=$branchId');
    if (status != null) params.add('status=$status');
    final query = params.isNotEmpty ? '?${params.join('&')}' : '';
    return '$baseUrl/tracking/live$query';
  }
  static String trackingTimeline(int employeeId, [String? date]) =>
      '$baseUrl/tracking/employees/$employeeId/timeline${date != null ? '?date=$date' : ''}';
  static String trackingToggle(int employeeId) =>
      '$baseUrl/tracking/employees/$employeeId/toggle';

  // KPI & Performance Score
  static String get kpiMySummary => '$baseUrl/kpi/my-summary';
  static String get kpiMyTasks => '$baseUrl/kpi/my-tasks';
  static String kpiTaskDetail(int id) => '$baseUrl/kpi/tasks/$id';
  static String kpiUpdateProgress(int id) => '$baseUrl/kpi/tasks/$id/progress';
  static String get kpiMetrics => '$baseUrl/kpi/metrics';

  // Todos
  static String get todos => '$baseUrl/todos';
  static String toggleTodo(int id) => '$baseUrl/todos/$id/toggle';
  static String deleteTodo(int id) => '$baseUrl/todos/$id';

  // Leaves & Gate Pass
  static String get leaveBalances => '$baseUrl/leaves/balances';
  static String get leaveTypes => '$baseUrl/leaves/types';
  static String get myLeaveRequests => '$baseUrl/leaves/my-requests';
  static String get applyLeave => '$baseUrl/leaves/apply';
  static String cancelLeave(int id) => '$baseUrl/leaves/$id/cancel';

  // Payroll & Advances
  static String get myPayslips => '$baseUrl/payroll/my-payslips';
  static String payslipDetail(int id) => '$baseUrl/payroll/my-payslips/$id';
  static String get salaryStructure => '$baseUrl/payroll/salary-structure';
  static String get myAdvances => '$baseUrl/payroll/my-advances';
  static String get requestAdvance => '$baseUrl/payroll/request-advance';

  // Assets
  static String get myAssignedAssets => '$baseUrl/assets/my-assigned';
  static String get reportAssetIssue => '$baseUrl/assets/report-issue';

  // Company Directory & Support
  static String get companyDirectory => '$baseUrl/company/directory';
  static String get helpCategories => '$baseUrl/help/categories';
  static String get myHelpTickets => '$baseUrl/help/my-tickets';
  static String get createHelpTicket => '$baseUrl/help/tickets';
  static String helpTicketDetail(int id) => '$baseUrl/help/tickets/$id';
  static String helpReplyTicket(int id) => '$baseUrl/help/tickets/$id/reply';
}

