import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../core/theme/app_colors.dart';
import '../dashboard/presentation/screens/dashboard_screen.dart';
import '../attendance/presentation/screens/attendance_screen.dart';
import '../tasks/presentation/screens/tasks_screen.dart';
import '../leaves/presentation/screens/leaves_screen.dart';
import '../payroll/presentation/screens/payroll_screen.dart';
import '../kpi/presentation/screens/kpi_screen.dart';
import '../helpdesk/presentation/screens/helpdesk_screen.dart';
import '../profile/presentation/screens/profile_screen.dart';
import '../navigation/presentation/controllers/navigation_controller.dart';
import '../navigation/data/models/navigation_model.dart';

class MainShellScreen extends ConsumerStatefulWidget {
  const MainShellScreen({super.key});

  @override
  ConsumerState<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends ConsumerState<MainShellScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final navAsync = ref.watch(navigationProvider);

    return navAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (err, stack) => _buildShellWithTabs(_defaultTabs()),
      data: (NavigationModel? navModel) {
        final tabs = _buildDynamicTabs(navModel);
        if (_currentIndex >= tabs.length) {
          _currentIndex = 0;
        }
        return _buildShellWithTabs(tabs, navModel);
      },
    );
  }

  List<_ShellTab> _defaultTabs() {
    return const [
      _ShellTab(
        destination: NavigationDestination(
          icon: Icon(LucideIcons.home, size: 20),
          selectedIcon: Icon(LucideIcons.home, size: 20, color: AppColors.primary),
          label: 'Home',
        ),
        screen: DashboardScreen(),
      ),
      _ShellTab(
        destination: NavigationDestination(
          icon: Icon(LucideIcons.clock, size: 20),
          selectedIcon: Icon(LucideIcons.clock, size: 20, color: AppColors.primary),
          label: 'Attendance',
        ),
        screen: AttendanceScreen(),
      ),
      _ShellTab(
        destination: NavigationDestination(
          icon: Icon(LucideIcons.user, size: 20),
          selectedIcon: Icon(LucideIcons.user, size: 20, color: AppColors.primary),
          label: 'Profile',
        ),
        screen: ProfileScreen(),
      ),
    ];
  }

  List<_ShellTab> _buildDynamicTabs(NavigationModel? nav) {
    final tabs = <_ShellTab>[];

    // Always include Home / Dashboard
    tabs.add(
      const _ShellTab(
        destination: NavigationDestination(
          icon: Icon(LucideIcons.home, size: 20),
          selectedIcon: Icon(LucideIcons.home, size: 20, color: AppColors.primary),
          label: 'Home',
        ),
        screen: DashboardScreen(),
      ),
    );

    // 1. Attendance & Punch (Core feature for all employees)
    final showAttendance = nav == null ||
        nav.categories.isEmpty ||
        nav.hasItem('attendance') ||
        nav.hasCapability('can_view_attendance') ||
        (nav.capabilities['can_view_attendance'] != false);

    if (showAttendance) {
      tabs.add(
        const _ShellTab(
          destination: NavigationDestination(
            icon: Icon(LucideIcons.clock, size: 20),
            selectedIcon: Icon(LucideIcons.clock, size: 20, color: AppColors.primary),
            label: 'Attendance',
          ),
          screen: AttendanceScreen(),
        ),
      );
    }

    if (nav != null) {

      // 2. Tasks & Todo
      if (nav.hasItem('tasks') || nav.hasCapability('can_view_todos')) {
        tabs.add(
          const _ShellTab(
            destination: NavigationDestination(
              icon: Icon(LucideIcons.checkSquare, size: 20),
              selectedIcon: Icon(LucideIcons.checkSquare, size: 20, color: AppColors.primary),
              label: 'Tasks',
            ),
            screen: TasksScreen(),
          ),
        );
      }

      // 3. Leaves & Gate Pass
      if (nav.hasItem('leaves') || nav.hasCapability('can_view_leaves')) {
        tabs.add(
          const _ShellTab(
            destination: NavigationDestination(
              icon: Icon(LucideIcons.calendarDays, size: 20),
              selectedIcon: Icon(LucideIcons.calendarDays, size: 20, color: AppColors.primary),
              label: 'Leaves',
            ),
            screen: LeavesScreen(),
          ),
        );
      }

      // 4. Payroll & Salary Advances
      if (nav.hasItem('payroll') ||
          nav.hasCapability('can_view_payroll') ||
          nav.permissions.contains('create_advances') ||
          nav.permissions.contains('create_loans') ||
          nav.permissions.contains('view_payroll')) {
        tabs.add(
          const _ShellTab(
            destination: NavigationDestination(
              icon: Icon(LucideIcons.banknote, size: 20),
              selectedIcon: Icon(LucideIcons.banknote, size: 20, color: AppColors.primary),
              label: 'Payroll',
            ),
            screen: PayrollScreen(),
          ),
        );
      }
    }

    // Always include Profile
    tabs.add(
      const _ShellTab(
        destination: NavigationDestination(
          icon: Icon(LucideIcons.user, size: 20),
          selectedIcon: Icon(LucideIcons.user, size: 20, color: AppColors.primary),
          label: 'Profile',
        ),
        screen: ProfileScreen(),
      ),
    );

    return tabs;
  }

  Widget _buildShellWithTabs(List<_ShellTab> tabs, [NavigationModel? nav]) {
    return Scaffold(
      drawer: _buildDynamicDrawer(nav),
      body: IndexedStack(
        index: _currentIndex,
        children: tabs.map((t) => t.screen).toList(),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border, width: 1)),
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          backgroundColor: AppColors.surface,
          indicatorColor: AppColors.primary.withValues(alpha: 0.2),
          onDestinationSelected: (index) {
            setState(() => _currentIndex = index);
          },
          destinations: tabs.map((t) => t.destination).toList(),
        ),
      ),
    );
  }

  Widget? _buildDynamicDrawer(NavigationModel? nav) {
    if (nav == null || nav.categories.isEmpty) return null;

    return Drawer(
      backgroundColor: AppColors.background,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(LucideIcons.briefcase, color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'GoldenEye Workspace',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Self-Service Portal',
                          style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  for (final category in nav.categories) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
                      child: Text(
                        category.title.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                    for (final item in category.items)
                      ListTile(
                        dense: true,
                        leading: Icon(
                          _getIconForName(item.icon),
                          size: 18,
                          color: AppColors.textSecondary,
                        ),
                        title: Text(
                          item.title,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                        ),
                        subtitle: item.subtitle != null
                            ? Text(
                                item.subtitle!,
                                style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                              )
                            : null,
                        trailing: const Icon(LucideIcons.chevronRight, size: 14, color: AppColors.textMuted),
                        onTap: () {
                          Navigator.of(context).pop(); // Close drawer
                          if (item.id == 'payroll' || item.route.contains('payroll')) {
                            Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const PayrollScreen()),
                            );
                          } else if (item.id == 'kpi' || item.route.contains('kpi')) {
                            Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const KpiScreen()),
                            );
                          } else if (item.id == 'help' ||
                              item.id == 'helpdesk' ||
                              item.route.contains('help') ||
                              item.route.contains('tickets')) {
                            Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const HelpdeskScreen()),
                            );
                          }
                        },
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getIconForName(String icon) {
    switch (icon.toLowerCase()) {
      case 'home':
      case 'dashboard':
        return LucideIcons.home;
      case 'clock':
      case 'attendance':
        return LucideIcons.clock;
      case 'check':
      case 'tasks':
      case 'todos':
        return LucideIcons.checkSquare;
      case 'analytics':
      case 'kpi':
      case 'target':
        return LucideIcons.trendingUp;
      case 'calendar':
      case 'leaves':
        return LucideIcons.calendarDays;
      case 'dollar-sign':
      case 'payroll':
      case 'payslips':
      case 'advances':
        return LucideIcons.banknote;
      case 'users':
      case 'directory':
        return LucideIcons.users;
      case 'help':
      case 'helpdesk':
      case 'tickets':
        return LucideIcons.helpCircle;
      case 'map-pin':
      case 'tracking':
        return LucideIcons.mapPin;
      case 'box':
      case 'assets':
        return LucideIcons.box;
      default:
        return LucideIcons.circle;
    }
  }
}

class _ShellTab {
  final NavigationDestination destination;
  final Widget screen;

  const _ShellTab({
    required this.destination,
    required this.screen,
  });
}
