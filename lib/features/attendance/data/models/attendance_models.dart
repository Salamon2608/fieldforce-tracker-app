class AttendanceToday {
  final String date;
  final bool isClockedIn;
  final String? firstCheckIn;
  final String? lastCheckOut;
  final dynamic workedHours;
  final dynamic workedMinutes;
  final dynamic breakMinutes;
  final dynamic lateMinutes;
  final dynamic earlyExitMins;
  final dynamic otMinutes;
  final int punchCount;
  final List<dynamic> punchHistory;
  final String approvalStatus;
  final bool isWithinGeofence;
  final dynamic distanceFromBranchMeters;
  final String? address;

  AttendanceToday({
    required this.date,
    required this.isClockedIn,
    this.firstCheckIn,
    this.lastCheckOut,
    required this.workedHours,
    required this.workedMinutes,
    this.breakMinutes = 0,
    required this.lateMinutes,
    this.earlyExitMins = 0,
    this.otMinutes = 0,
    required this.punchCount,
    required this.punchHistory,
    this.approvalStatus = 'approved',
    this.isWithinGeofence = true,
    this.distanceFromBranchMeters,
    this.address,
  });

  String get displayWorkedTime {
    if (workedHours == null || workedHours == '—' || workedHours == '-') {
      return '$workedMinutes m';
    }
    return '${workedHours}h ${workedMinutes}m';
  }

  factory AttendanceToday.fromJson(Map<String, dynamic> json) {
    return AttendanceToday(
      date: json['date']?.toString() ?? '',
      isClockedIn: json['is_clocked_in'] == true,
      firstCheckIn: json['first_check_in']?.toString(),
      lastCheckOut: json['last_check_out']?.toString(),
      workedHours: json['worked_hours'] ?? 0,
      workedMinutes: json['worked_minutes'] ?? 0,
      breakMinutes: json['break_minutes'] ?? 0,
      lateMinutes: json['late_minutes'] ?? 0,
      earlyExitMins: json['early_exit_mins'] ?? 0,
      otMinutes: json['ot_minutes'] ?? 0,
      punchCount: json['punch_count'] is int
          ? json['punch_count']
          : int.tryParse(json['punch_count']?.toString() ?? '0') ?? 0,
      punchHistory: json['punch_history'] as List<dynamic>? ?? [],
      approvalStatus: json['approval_status']?.toString().toLowerCase() ?? 'approved',
      isWithinGeofence: json['is_within_geofence'] != false,
      distanceFromBranchMeters: json['distance_from_branch_meters'],
      address: json['address']?.toString(),
    );
  }
}

class AttendanceMonthlySummary {
  final int month;
  final int year;
  final int totalCalendarDays;
  final num presentDays;
  final num lateDays;
  final num leaveDays;
  final num holidayDays;
  final num totalWorkedHours;
  final num totalOtHours;

  const AttendanceMonthlySummary({
    required this.month,
    required this.year,
    required this.totalCalendarDays,
    required this.presentDays,
    required this.lateDays,
    required this.leaveDays,
    required this.holidayDays,
    required this.totalWorkedHours,
    required this.totalOtHours,
  });

  factory AttendanceMonthlySummary.fromJson(Map<String, dynamic> json) {
    return AttendanceMonthlySummary(
      month: json['month'] is int ? json['month'] : int.tryParse(json['month']?.toString() ?? '0') ?? 0,
      year: json['year'] is int ? json['year'] : int.tryParse(json['year']?.toString() ?? '0') ?? 0,
      totalCalendarDays: json['total_calendar_days'] is int
          ? json['total_calendar_days']
          : int.tryParse(json['total_calendar_days']?.toString() ?? '0') ?? 0,
      presentDays: (json['present_days'] as num?) ?? 0,
      lateDays: (json['late_days'] as num?) ?? 0,
      leaveDays: (json['leave_days'] as num?) ?? 0,
      holidayDays: (json['holiday_days'] as num?) ?? 0,
      totalWorkedHours: (json['total_worked_hours'] as num?) ?? 0,
      totalOtHours: (json['total_ot_hours'] as num?) ?? 0,
    );
  }
}

class AttendanceHistoryLog {
  final int id;
  final String date;
  final String day;
  final String? checkIn;
  final String? checkOut;
  final String workedHours;
  final String status;
  final String approvalStatus;
  final bool isWithinGeofence;
  final dynamic distanceFromBranchMeters;
  final String? address;
  final String? selfieUrl;

  const AttendanceHistoryLog({
    required this.id,
    required this.date,
    required this.day,
    this.checkIn,
    this.checkOut,
    required this.workedHours,
    required this.status,
    required this.approvalStatus,
    this.isWithinGeofence = true,
    this.distanceFromBranchMeters,
    this.address,
    this.selfieUrl,
  });

  bool get isApproved => approvalStatus == 'approved';
  bool get isPending => approvalStatus == 'pending';
  bool get isRejected => approvalStatus == 'rejected';

  factory AttendanceHistoryLog.fromJson(Map<String, dynamic> json) {
    return AttendanceHistoryLog(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      date: json['date']?.toString() ?? '',
      day: json['day']?.toString() ?? '',
      checkIn: json['check_in']?.toString(),
      checkOut: json['check_out']?.toString(),
      workedHours: json['worked_hours']?.toString() ?? '—',
      status: json['status']?.toString() ?? 'Present',
      approvalStatus: json['approval_status']?.toString().toLowerCase() ?? 'approved',
      isWithinGeofence: json['is_within_geofence'] != false,
      distanceFromBranchMeters: json['distance_from_branch_meters'],
      address: json['address']?.toString(),
      selfieUrl: json['selfie_url']?.toString(),
    );
  }
}

class AttendanceApprovalItem {
  final int id;
  final String employeeName;
  final String employeeNo;
  final String? branchName;
  final String date;
  final String punchType;
  final String punchTime;
  final double? gpsLat;
  final double? gpsLng;
  final String? address;
  final bool isWithinGeofence;
  final dynamic distanceMeters;
  final String? selfieUrl;
  final String? note;

  const AttendanceApprovalItem({
    required this.id,
    required this.employeeName,
    required this.employeeNo,
    this.branchName,
    required this.date,
    required this.punchType,
    required this.punchTime,
    this.gpsLat,
    this.gpsLng,
    this.address,
    this.isWithinGeofence = true,
    this.distanceMeters,
    this.selfieUrl,
    this.note,
  });

  factory AttendanceApprovalItem.fromJson(Map<String, dynamic> json) {
    final emp = json['employee'] as Map<String, dynamic>?;
    return AttendanceApprovalItem(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      employeeName: emp?['name']?.toString() ?? json['employee_name']?.toString() ?? 'Employee',
      employeeNo: emp?['employee_no']?.toString() ?? json['employee_no']?.toString() ?? '',
      branchName: emp?['branch']?.toString() ?? json['branch']?.toString(),
      date: json['date']?.toString() ?? '',
      punchType: json['punch_type']?.toString().toUpperCase() ?? 'PUNCH',
      punchTime: json['punch_time']?.toString() ?? json['time']?.toString() ?? '',
      gpsLat: (json['gps_lat'] as num?)?.toDouble() ?? (json['latitude'] as num?)?.toDouble(),
      gpsLng: (json['gps_lng'] as num?)?.toDouble() ?? (json['longitude'] as num?)?.toDouble(),
      address: json['address']?.toString(),
      isWithinGeofence: json['is_within_geofence'] != false,
      distanceMeters: json['distance_from_branch_meters'] ?? json['distance_meters'],
      selfieUrl: json['selfie_url']?.toString(),
      note: json['note']?.toString() ?? json['notes']?.toString(),
    );
  }
}

/// Daily Attendance Log / Roster Item (GET /api/v1/attendance)
class AttendanceRosterItem {
  final int employeeId;
  final String employeeName;
  final String employeeNo;
  final String? departmentName;
  final String? designationName;
  final String? shiftName;
  final String? shiftTime;
  final String attendanceDate;
  final String? checkIn;
  final String? checkOut;
  final String workedHours;
  final int workedMinutes;
  final int lateMinutes;
  final int otMinutes;
  final String status;
  final bool isPresent;
  final bool isOnLeave;
  final String? leaveType;
  final String? notes;

  const AttendanceRosterItem({
    required this.employeeId,
    required this.employeeName,
    required this.employeeNo,
    this.departmentName,
    this.designationName,
    this.shiftName,
    this.shiftTime,
    required this.attendanceDate,
    this.checkIn,
    this.checkOut,
    required this.workedHours,
    required this.workedMinutes,
    required this.lateMinutes,
    required this.otMinutes,
    required this.status,
    required this.isPresent,
    required this.isOnLeave,
    this.leaveType,
    this.notes,
  });

  factory AttendanceRosterItem.fromJson(Map<String, dynamic> json) {
    final emp = json['employee'] as Map<String, dynamic>?;
    final shift = emp?['shift'] as Map<String, dynamic>? ?? json['shift'] as Map<String, dynamic>?;
    final dept = emp?['department'] as Map<String, dynamic>?;
    final desig = emp?['designation'] as Map<String, dynamic>?;

    final startTime = shift?['start_time']?.toString() ?? '';
    final endTime = shift?['end_time']?.toString() ?? '';
    final shiftTimeDisplay = startTime.isNotEmpty && endTime.isNotEmpty
        ? '$startTime - $endTime'
        : null;

    final isPres = json['is_present'] == true ||
        json['status']?.toString().toLowerCase() == 'present';

    return AttendanceRosterItem(
      employeeId: json['employee_id'] is int
          ? json['employee_id']
          : int.tryParse(json['employee_id']?.toString() ?? '0') ?? 0,
      employeeName: emp?['name']?.toString() ?? 'Employee',
      employeeNo: emp?['employee_no']?.toString() ?? '',
      departmentName: dept?['name']?.toString(),
      designationName: desig?['name']?.toString(),
      shiftName: shift?['name']?.toString() ?? 'General',
      shiftTime: shiftTimeDisplay,
      attendanceDate: json['attendance_date']?.toString() ?? json['date']?.toString() ?? '',
      checkIn: json['check_in']?.toString() ?? json['first_check_in']?.toString(),
      checkOut: json['check_out']?.toString() ?? json['last_check_out']?.toString(),
      workedHours: json['worked_hours']?.toString() ?? '—',
      workedMinutes: json['worked_minutes'] is int
          ? json['worked_minutes']
          : int.tryParse(json['worked_minutes']?.toString() ?? '0') ?? 0,
      lateMinutes: json['late_minutes'] is int
          ? json['late_minutes']
          : int.tryParse(json['late_minutes']?.toString() ?? '0') ?? 0,
      otMinutes: json['ot_minutes'] is int
          ? json['ot_minutes']
          : int.tryParse(json['ot_minutes']?.toString() ?? '0') ?? 0,
      status: json['status']?.toString().toUpperCase() ?? (isPres ? 'PRESENT' : 'ABSENT'),
      isPresent: isPres,
      isOnLeave: json['is_on_leave'] == true,
      leaveType: json['leave_type']?.toString(),
      notes: json['notes']?.toString(),
    );
  }
}

/// Monthly Analytical Report (GET /api/v1/attendance/report)
class AttendanceMonthlyReportData {
  final int year;
  final int month;
  final int daysInMonth;
  final String totalPresent;
  final String totalWorkedTime;
  final String avgWorkedPerDay;
  final num avgLateMinutes;
  final int totalLateCount;
  final String totalLateMinsStr;
  final String totalLeaves;
  final num totalOtHours;
  final Map<String, dynamic> breakdown;
  final List<AttendanceReportRow> rows;

  const AttendanceMonthlyReportData({
    required this.year,
    required this.month,
    required this.daysInMonth,
    required this.totalPresent,
    required this.totalWorkedTime,
    required this.avgWorkedPerDay,
    required this.avgLateMinutes,
    required this.totalLateCount,
    required this.totalLateMinsStr,
    required this.totalLeaves,
    required this.totalOtHours,
    required this.breakdown,
    required this.rows,
  });

  factory AttendanceMonthlyReportData.fromJson(Map<String, dynamic> json) {
    final stats = json['stats'] as Map<String, dynamic>? ??
        json['reportStats'] as Map<String, dynamic>? ??
        {};
    final breakdown = stats['breakdown'] as Map<String, dynamic>? ?? {};
    final rawRows = json['rows'] as List<dynamic>? ?? [];

    return AttendanceMonthlyReportData(
      year: json['year'] is int ? json['year'] : int.tryParse(json['year']?.toString() ?? '0') ?? 0,
      month: json['month'] is int ? json['month'] : int.tryParse(json['month']?.toString() ?? '0') ?? 0,
      daysInMonth: json['daysInMonth'] is int
          ? json['daysInMonth']
          : int.tryParse(json['daysInMonth']?.toString() ?? '0') ?? 30,
      totalPresent: stats['total_present']?.toString() ?? '0',
      totalWorkedTime: stats['total_worked_time']?.toString() ?? '0h',
      avgWorkedPerDay: stats['avg_worked_per_day']?.toString() ?? '0h',
      avgLateMinutes: (stats['avg_late_minutes'] as num?) ?? 0,
      totalLateCount: stats['total_late_count'] is int
          ? stats['total_late_count']
          : int.tryParse(stats['total_late_count']?.toString() ?? '0') ?? 0,
      totalLateMinsStr: stats['total_late_mins_str']?.toString() ?? '0m',
      totalLeaves: stats['total_leaves']?.toString() ?? '0',
      totalOtHours: (stats['total_ot_hours'] as num?) ?? 0,
      breakdown: breakdown,
      rows: rawRows.map((e) => AttendanceReportRow.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }
}

class AttendanceReportRow {
  final String name;
  final String empNo;
  final int? branchId;
  final Map<String, dynamic> days;

  const AttendanceReportRow({
    required this.name,
    required this.empNo,
    this.branchId,
    required this.days,
  });

  factory AttendanceReportRow.fromJson(Map<String, dynamic> json) {
    return AttendanceReportRow(
      name: json['name']?.toString() ?? 'Employee',
      empNo: json['emp_no']?.toString() ?? '',
      branchId: json['branch_id'] is int ? json['branch_id'] : null,
      days: json['days'] as Map<String, dynamic>? ?? {},
    );
  }
}

/// Quarterly Attendance Report (GET /api/v1/attendance/report/quarterly)
class AttendanceQuarterlyReportData {
  final int year;
  final int quarter;
  final List<int> months;
  final List<String> monthNames;
  final String totalPresent;
  final String totalWorkedTime;
  final num avgLateMinutes;
  final num totalOtHours;
  final List<QuarterlyRow> rows;

  const AttendanceQuarterlyReportData({
    required this.year,
    required this.quarter,
    required this.months,
    required this.monthNames,
    required this.totalPresent,
    required this.totalWorkedTime,
    required this.avgLateMinutes,
    required this.totalOtHours,
    required this.rows,
  });

  factory AttendanceQuarterlyReportData.fromJson(Map<String, dynamic> json) {
    final stats = json['stats'] as Map<String, dynamic>? ?? {};
    final rawMonths = json['months'] as List<dynamic>? ?? [];
    final rawMonthNames = json['monthNames'] as List<dynamic>? ?? [];
    final rawRows = json['rows'] as List<dynamic>? ?? [];

    return AttendanceQuarterlyReportData(
      year: json['year'] is int ? json['year'] : int.tryParse(json['year']?.toString() ?? '0') ?? 0,
      quarter: json['quarter'] is int ? json['quarter'] : int.tryParse(json['quarter']?.toString() ?? '0') ?? 0,
      months: rawMonths.map((e) => int.tryParse(e.toString()) ?? 0).toList(),
      monthNames: rawMonthNames.map((e) => e.toString()).toList(),
      totalPresent: stats['total_present']?.toString() ?? '0',
      totalWorkedTime: stats['total_worked_time']?.toString() ?? '0h',
      avgLateMinutes: (stats['avg_late_minutes'] as num?) ?? 0,
      totalOtHours: (stats['total_ot_hours'] as num?) ?? 0,
      rows: rawRows.map((e) => QuarterlyRow.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }
}

class QuarterlyRow {
  final String name;
  final String empNo;
  final int totalPresent;
  final String totalHrs;
  final String otHrs;
  final Map<String, dynamic> months;

  const QuarterlyRow({
    required this.name,
    required this.empNo,
    required this.totalPresent,
    required this.totalHrs,
    required this.otHrs,
    required this.months,
  });

  factory QuarterlyRow.fromJson(Map<String, dynamic> json) {
    return QuarterlyRow(
      name: json['name']?.toString() ?? 'Employee',
      empNo: json['emp_no']?.toString() ?? '',
      totalPresent: json['total_p'] is int
          ? json['total_p']
          : int.tryParse(json['total_p']?.toString() ?? '0') ?? 0,
      totalHrs: json['total_hrs']?.toString() ?? '0h',
      otHrs: json['ot_hrs']?.toString() ?? '0h',
      months: json['months'] as Map<String, dynamic>? ?? {},
    );
  }
}
