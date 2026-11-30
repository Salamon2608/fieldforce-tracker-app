import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../navigation/presentation/controllers/navigation_controller.dart';
import '../../data/models/attendance_models.dart';
import '../controllers/attendance_controller.dart';
import '../widgets/punch_action_dialog.dart';

class AttendanceScreen extends ConsumerStatefulWidget {
  const AttendanceScreen({super.key});

  @override
  ConsumerState<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends ConsumerState<AttendanceScreen>
    with SingleTickerProviderStateMixin {
  TabController? _tabController;
  int _analyticsSubTab = 0; // 0 = Monthly Analytics, 1 = Quarterly Trends

  @override
  void dispose() {
    _tabController?.dispose();
    super.dispose();
  }

  void _changeMonth(int delta) {
    final filter = ref.read(attendanceFilterProvider);
    var newMonth = filter.month + delta;
    var newYear = filter.year;

    if (newMonth < 1) {
      newMonth = 12;
      newYear--;
    } else if (newMonth > 12) {
      newMonth = 1;
      newYear++;
    }

    ref.read(attendanceFilterProvider.notifier).state =
        AttendanceFilter(month: newMonth, year: newYear);
  }

  void _changeRosterDate(int daysDelta) {
    final currentDateStr = ref.read(attendanceRosterDateProvider);
    final dt = DateTime.tryParse(currentDateStr) ?? DateTime.now();
    final newDt = dt.add(Duration(days: daysDelta));
    final y = newDt.year.toString().padLeft(4, '0');
    final m = newDt.month.toString().padLeft(2, '0');
    final d = newDt.day.toString().padLeft(2, '0');
    ref.read(attendanceRosterDateProvider.notifier).state = '$y-$m-$d';
  }

  @override
  Widget build(BuildContext context) {
    final nav = ref.watch(navigationProvider).value;
    final canApprove = nav?.hasCapability('can_approve_attendance') == true ||
        nav?.permissions.contains('approve_attendance') == true;

    final expectedLength = canApprove ? 4 : 3;
    if (_tabController == null || _tabController!.length != expectedLength) {
      _tabController?.dispose();
      _tabController = TabController(length: expectedLength, vsync: this);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Attendance Hub'),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.refreshCw, size: 20),
            tooltip: 'Refresh Data',
            onPressed: () {
              ref.read(attendanceProvider.notifier).fetchTodayStatus();
              ref.invalidate(attendanceMonthlySummaryProvider);
              ref.invalidate(attendanceHistoryProvider);
              ref.invalidate(attendanceDailyRosterProvider);
              ref.invalidate(attendanceMonthlyReportProvider);
              ref.invalidate(attendanceQuarterlyReportProvider);
              if (canApprove) ref.invalidate(attendanceApprovalsProvider);
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          indicatorColor: AppColors.primary,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          tabs: [
            const Tab(icon: Icon(LucideIcons.fingerprint, size: 18), text: 'My Punches'),
            const Tab(icon: Icon(LucideIcons.calendar, size: 18), text: 'Daily Logs'),
            const Tab(icon: Icon(LucideIcons.barChart2, size: 18), text: 'Analytics'),
            if (canApprove)
              const Tab(icon: Icon(LucideIcons.shieldCheck, size: 18), text: 'Approvals'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildMyAttendanceTab(),
          _buildDailyRosterTab(),
          _buildAnalyticsTab(),
          if (canApprove) _buildApprovalsTab(),
        ],
      ),
    );
  }

  // =============================================================
  // TAB 1: MY PUNCHES & HISTORY
  // =============================================================
  Widget _buildMyAttendanceTab() {
    final attendanceTodayAsync = ref.watch(attendanceProvider);
    final summaryAsync = ref.watch(attendanceMonthlySummaryProvider);
    final historyAsync = ref.watch(attendanceHistoryProvider);
    final filter = ref.watch(attendanceFilterProvider);

    final monthName = DateFormat('MMMM yyyy').format(DateTime(filter.year, filter.month));

    return RefreshIndicator(
      onRefresh: () async {
        ref.read(attendanceProvider.notifier).fetchTodayStatus();
        ref.invalidate(attendanceMonthlySummaryProvider);
        ref.invalidate(attendanceHistoryProvider);
      },
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        children: [
          // 1. Shift Summary Card
          attendanceTodayAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (err, _) => Card(
              color: AppColors.surface,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(LucideIcons.alertCircle, color: AppColors.error),
                    const SizedBox(width: 12),
                    Expanded(child: Text('Failed to load status: $err')),
                  ],
                ),
              ),
            ),
            data: (AttendanceToday att) => _buildTodayStatusCard(att),
          ),
          const SizedBox(height: 20),

          // 2. Month Selector Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(LucideIcons.chevronLeft, size: 20),
                  onPressed: () => _changeMonth(-1),
                ),
                Text(
                  monthName,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                IconButton(
                  icon: const Icon(LucideIcons.chevronRight, size: 20),
                  onPressed: () => _changeMonth(1),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 3. Monthly Metrics Grid
          summaryAsync.when(
            loading: () => const LinearProgressIndicator(),
            error: (_, _) => const SizedBox.shrink(),
            data: (summary) {
              if (summary == null) return const SizedBox.shrink();
              return Row(
                children: [
                  Expanded(
                    child: _buildMetricTile(
                      'Present',
                      '${summary.presentDays}d',
                      AppColors.success,
                      LucideIcons.userCheck,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildMetricTile(
                      'Late',
                      '${summary.lateDays}d',
                      Colors.amber,
                      LucideIcons.clock,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildMetricTile(
                      'Leaves',
                      '${summary.leaveDays}d',
                      Colors.orange,
                      LucideIcons.calendarDays,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildMetricTile(
                      'Hours',
                      '${summary.totalWorkedHours}h',
                      AppColors.primary,
                      LucideIcons.hourglass,
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 24),

          // 4. Punch History Logs Header
          const Text(
            'Daily Attendance Logs',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),

          // 5. Day-by-Day Log List
          historyAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (err, _) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('Failed to load history: $err'),
              ),
            ),
            data: (logs) {
              if (logs.isEmpty) {
                return Container(
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Center(
                    child: Column(
                      children: [
                        Icon(LucideIcons.calendarX, size: 40, color: AppColors.textMuted),
                        SizedBox(height: 12),
                        Text(
                          'No attendance logs recorded for this month',
                          style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return Column(
                children: logs.map((log) => _buildHistoryCard(log)).toList(),
              );
            },
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildTodayStatusCard(AttendanceToday att) {
    final isClockedIn = att.isClockedIn;
    final statusColor = isClockedIn ? AppColors.accent : AppColors.error;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: statusColor,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isClockedIn ? 'CLOCKED IN' : 'NOT CLOCKED IN',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: statusColor,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
              if (att.isWithinGeofence)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    children: [
                      Icon(LucideIcons.mapPin, size: 12, color: AppColors.success),
                      SizedBox(width: 4),
                      Text(
                        'On-Site',
                        style: TextStyle(fontSize: 11, color: AppColors.success, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    children: [
                      Icon(LucideIcons.navigation, size: 12, color: Colors.orange),
                      SizedBox(width: 4),
                      Text(
                        'Off-Site',
                        style: TextStyle(fontSize: 11, color: Colors.orange, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('First In', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                    const SizedBox(height: 2),
                    Text(
                      att.firstCheckIn ?? '--:--',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Last Out', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                    const SizedBox(height: 2),
                    Text(
                      att.lastCheckOut ?? '--:--',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Hours Logged', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                    const SizedBox(height: 2),
                    Text(
                      att.displayWorkedTime,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.primary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 28, color: AppColors.border),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: isClockedIn ? AppColors.error : AppColors.accent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                PunchActionDialog.show(context, isClockIn: !isClockedIn);
              },
              icon: Icon(isClockedIn ? LucideIcons.logOut : LucideIcons.logIn, size: 18),
              label: Text(
                isClockedIn ? 'Clock Out with GPS' : 'Clock In with GPS',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricTile(String title, String value, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
              Icon(icon, size: 14, color: color),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: color),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryCard(AttendanceHistoryLog log) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                log.date,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _getStatusColor(log.status).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  log.status.toUpperCase(),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: _getStatusColor(log.status),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Check In', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                  Text(log.checkIn ?? '--:--', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Check Out', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                  Text(log.checkOut ?? '--:--', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text('Hours Logged', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                  Text('${log.workedHours}h', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.primary)),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  // =============================================================
  // TAB 2: DAILY ATTENDANCE LOGS (ROSTER VIEW)
  // GET /api/v1/attendance?date=YYYY-MM-DD
  // =============================================================
  Widget _buildDailyRosterTab() {
    final selectedDate = ref.watch(attendanceRosterDateProvider);
    final rosterAsync = ref.watch(attendanceDailyRosterProvider);

    DateTime? parsedDate = DateTime.tryParse(selectedDate);
    final formattedDateDisplay = parsedDate != null
        ? DateFormat('EEEE, dd MMM yyyy').format(parsedDate)
        : selectedDate;

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(attendanceDailyRosterProvider);
      },
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        children: [
          // Date Picker & Stepper Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(LucideIcons.chevronLeft, size: 20),
                  onPressed: () => _changeRosterDate(-1),
                ),
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: parsedDate ?? DateTime.now(),
                      firstDate: DateTime(2024),
                      lastDate: DateTime(2030),
                    );
                    if (picked != null) {
                      final y = picked.year.toString().padLeft(4, '0');
                      final m = picked.month.toString().padLeft(2, '0');
                      final d = picked.day.toString().padLeft(2, '0');
                      ref.read(attendanceRosterDateProvider.notifier).state = '$y-$m-$d';
                    }
                  },
                  child: Row(
                    children: [
                      const Icon(LucideIcons.calendarDays, size: 16, color: AppColors.primary),
                      const SizedBox(width: 8),
                      Text(
                        formattedDateDisplay,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(LucideIcons.chevronRight, size: 20),
                  onPressed: () => _changeRosterDate(1),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Daily Logs List
          rosterAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (err, _) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('Failed to load roster logs: $err'),
              ),
            ),
            data: (List<AttendanceRosterItem> items) {
              if (items.isEmpty) {
                return Container(
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Center(
                    child: Column(
                      children: [
                        Icon(LucideIcons.clipboardList, size: 40, color: AppColors.textMuted),
                        SizedBox(height: 12),
                        Text(
                          'No attendance logs recorded for this day',
                          style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return Column(
                children: items.map((item) => _buildRosterCard(item)).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildRosterCard(AttendanceRosterItem item) {
    final statusColor = _getStatusColor(item.status);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.employeeName,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${item.employeeNo} • ${item.departmentName ?? 'Department'} • ${item.designationName ?? ''}',
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  item.status,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: statusColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(LucideIcons.clock4, size: 14, color: AppColors.textMuted),
                const SizedBox(width: 6),
                Text(
                  'Shift: ${item.shiftName ?? 'General'}${item.shiftTime != null ? ' (${item.shiftTime})' : ''}',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Check In', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                  const SizedBox(height: 2),
                  Text(item.checkIn ?? '--:--', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Check Out', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                  const SizedBox(height: 2),
                  Text(item.checkOut ?? '--:--', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text('Total Hours', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                  const SizedBox(height: 2),
                  Text(
                    item.workedHours,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.primary),
                  ),
                ],
              ),
            ],
          ),
          if (item.lateMinutes > 0 || item.otMinutes > 0) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                if (item.lateMinutes > 0)
                  Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.amber.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '${item.lateMinutes}m Late',
                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Colors.amber),
                    ),
                  ),
                if (item.otMinutes > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.success.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '${item.otMinutes}m OT',
                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.success),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // =============================================================
  // TAB 3: REPORTS & ANALYTICS
  // GET /api/v1/attendance/report & /api/v1/attendance/report/quarterly
  // =============================================================
  Widget _buildAnalyticsTab() {
    return Column(
      children: [
        // Sub-Tab Switcher
        Container(
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => setState(() => _analyticsSubTab = 0),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: _analyticsSubTab == 0 ? AppColors.primary : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: Text(
                        'Monthly Analysis',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: _analyticsSubTab == 0 ? Colors.white : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => setState(() => _analyticsSubTab = 1),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: _analyticsSubTab == 1 ? AppColors.primary : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: Text(
                        'Quarterly Trends',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: _analyticsSubTab == 1 ? Colors.white : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        // Sub-Tab Content
        Expanded(
          child: _analyticsSubTab == 0
              ? _buildMonthlyAnalysisView()
              : _buildQuarterlyTrendsView(),
        ),
      ],
    );
  }

  Widget _buildMonthlyAnalysisView() {
    final reportAsync = ref.watch(attendanceMonthlyReportProvider);
    final filter = ref.watch(attendanceFilterProvider);
    final monthName = DateFormat('MMMM yyyy').format(DateTime(filter.year, filter.month));

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(attendanceMonthlyReportProvider);
      },
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          // Month Selector
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(LucideIcons.chevronLeft, size: 20),
                  onPressed: () => _changeMonth(-1),
                ),
                Text(
                  monthName,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                IconButton(
                  icon: const Icon(LucideIcons.chevronRight, size: 20),
                  onPressed: () => _changeMonth(1),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          reportAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(40),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (err, _) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('Failed to load analytical report: $err'),
              ),
            ),
            data: (AttendanceMonthlyReportData? data) {
              if (data == null) {
                return const Center(child: Text('No analytical data available.'));
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // KPI Analytics Grid
                  Row(
                    children: [
                      Expanded(
                        child: _buildMetricTile(
                          'Total Present',
                          '${data.totalPresent}d',
                          AppColors.success,
                          LucideIcons.userCheck,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildMetricTile(
                          'Worked Time',
                          data.totalWorkedTime,
                          AppColors.primary,
                          LucideIcons.hourglass,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _buildMetricTile(
                          'Avg / Day',
                          data.avgWorkedPerDay,
                          Colors.cyan,
                          LucideIcons.activity,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildMetricTile(
                          'Late Hours',
                          data.totalLateMinsStr,
                          Colors.amber,
                          LucideIcons.clock,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Working Days Breakdown Card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Monthly Breakdown Summary',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 12),
                        _buildBreakdownRow('Target Working Days', '${data.breakdown['target_days'] ?? data.daysInMonth} days'),
                        _buildBreakdownRow('Actual Present Days', '${data.breakdown['present_days'] ?? data.totalPresent} days'),
                        _buildBreakdownRow('Half Days Logged', '${data.breakdown['half_days'] ?? 0} days'),
                        _buildBreakdownRow('Weekly Offs', '${data.breakdown['week_off'] ?? 0} days'),
                        _buildBreakdownRow('Festival Holidays', '${data.breakdown['festival_holidays'] ?? 0} days'),
                        _buildBreakdownRow('Leaves Taken', '${data.breakdown['leave'] ?? data.totalLeaves} days'),
                        _buildBreakdownRow('Late Punches Count', '${data.totalLateCount} times'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildBreakdownRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildQuarterlyTrendsView() {
    final quarterlyAsync = ref.watch(attendanceQuarterlyReportProvider);

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(attendanceQuarterlyReportProvider);
      },
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          quarterlyAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(40),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (err, _) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('Failed to load quarterly trends: $err'),
              ),
            ),
            data: (AttendanceQuarterlyReportData? data) {
              if (data == null) {
                return const Center(child: Text('No quarterly data available.'));
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Quarter Overview Banner
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Quarter ${data.quarter} (${data.year}) Overview',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.white.withValues(alpha: 0.85),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          data.totalWorkedTime,
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Total Hours Logged across ${data.monthNames.join(', ')}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.white.withValues(alpha: 0.8),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  const Text(
                    'Employee Quarterly Breakdown',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),

                  for (final row in data.rows) ...[
                    Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                row.name,
                                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${row.totalPresent} Present Days',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${row.empNo} • Total Logged: ${row.totalHrs}',
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                          ),
                          const Divider(height: 20, color: AppColors.border),

                          // Month-by-Month Progress Row
                          for (final mEntry in row.months.entries) ...[
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    _getMonthName(int.tryParse(mEntry.key) ?? 0),
                                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                                  ),
                                  Text(
                                    '${mEntry.value['present'] ?? 0} days (${((mEntry.value['worked_minutes'] ?? 0) / 60).toStringAsFixed(1)}h)',
                                    style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  String _getMonthName(int m) {
    if (m < 1 || m > 12) return 'Month $m';
    const names = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return names[m - 1];
  }

  // =============================================================
  // TAB 4: MANAGER APPROVALS QUEUE
  // GET /api/v1/attendance/approvals
  // =============================================================
  Widget _buildApprovalsTab() {
    final approvalsAsync = ref.watch(attendanceApprovalsProvider);

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(attendanceApprovalsProvider);
      },
      child: approvalsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Failed to load pending approvals: $err'),
          ),
        ),
        data: (List<AttendanceApprovalItem> items) {
          if (items.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.success.withValues(alpha: 0.1),
                    ),
                    child: const Icon(LucideIcons.checkCircle2, size: 48, color: AppColors.success),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'No Pending Approvals',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'All mobile attendance punches have been reviewed.',
                    style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            itemBuilder: (ctx, idx) => _buildApprovalCard(items[idx]),
          );
        },
      ),
    );
  }

  Widget _buildApprovalCard(AttendanceApprovalItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.employeeName,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${item.employeeNo}${item.branchName != null ? ' • ${item.branchName}' : ''}',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: (item.punchType == 'IN' ? AppColors.accent : AppColors.error).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  item.punchType,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: item.punchType == 'IN' ? AppColors.accent : AppColors.error,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(LucideIcons.clock, size: 14, color: AppColors.textMuted),
              const SizedBox(width: 6),
              Text(
                '${item.date} at ${item.punchTime}',
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ],
          ),
          if (item.address != null && item.address!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(LucideIcons.mapPin, size: 14, color: AppColors.textMuted),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    item.address!,
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                item.isWithinGeofence ? LucideIcons.checkCircle : LucideIcons.alertTriangle,
                size: 14,
                color: item.isWithinGeofence ? AppColors.success : Colors.orange,
              ),
              const SizedBox(width: 6),
              Text(
                item.isWithinGeofence ? 'Within Geofence' : 'Off-Site Punch',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: item.isWithinGeofence ? AppColors.success : Colors.orange,
                ),
              ),
            ],
          ),
          if (item.note != null && item.note!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Note: "${item.note}"',
              style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: AppColors.textSecondary),
            ),
          ],
          const SizedBox(height: 14),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: const BorderSide(color: AppColors.error),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  onPressed: () => _showRejectDialog(item.id),
                  child: const Text('Reject'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  onPressed: () => _handleApprove(item.id),
                  child: const Text('Approve'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _handleApprove(int id) async {
    final ok = await AttendanceApprovalService.approvePunch(id);
    if (mounted) {
      if (ok) {
        ref.invalidate(attendanceApprovalsProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Punch approved successfully!'), backgroundColor: AppColors.success),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to approve punch.'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  void _showRejectDialog(int id) {
    final reasonController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Reject Punch'),
        content: TextField(
          controller: reasonController,
          decoration: const InputDecoration(
            hintText: 'Reason for rejection (e.g. Location mismatch)',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () async {
              final reason = reasonController.text.trim();
              if (reason.isEmpty) return;
              Navigator.pop(ctx);
              final ok = await AttendanceApprovalService.rejectPunch(id, reason: reason);
              if (mounted) {
                if (ok) {
                  ref.invalidate(attendanceApprovalsProvider);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Punch rejected.'), backgroundColor: AppColors.error),
                  );
                }
              }
            },
            child: const Text('Confirm Reject'),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'present':
        return AppColors.success;
      case 'late':
        return Colors.amber;
      case 'absent':
        return AppColors.error;
      case 'half_day':
        return Colors.orange;
      case 'leave':
      case 'on_leave':
        return Colors.purple;
      default:
        return AppColors.textSecondary;
    }
  }
}
