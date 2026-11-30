import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../leaves/presentation/screens/leaves_screen.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);
    final employee = authState.employee;
    final user = authState.user;
    final company = authState.company;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile & Workspace'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // User Avatar Card
            Center(
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 40,
                    backgroundColor: AppColors.primary.withValues(alpha: 0.2),
                    child: Text(
                      employee?.firstName.isNotEmpty == true ? employee!.firstName[0].toUpperCase() : 'E',
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    employee?.fullName ?? user?.name ?? 'Employee',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    employee?.designation ?? 'Team Member',
                    style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Employee Details Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _infoRow(LucideIcons.hash, 'Employee ID', employee?.employeeNo ?? 'EMP001'),
                    const Divider(height: 20),
                    _infoRow(LucideIcons.mail, 'Work Email', user?.email ?? 'N/A'),
                    const Divider(height: 20),
                    _infoRow(LucideIcons.phone, 'Phone', employee?.phone ?? 'N/A'),
                    const Divider(height: 20),
                    _infoRow(LucideIcons.mapPin, 'Branch', employee?.branch ?? 'Headquarters'),
                    const Divider(height: 20),
                    _infoRow(LucideIcons.layers, 'Department', employee?.department ?? 'General'),
                    const Divider(height: 20),
                    _infoRow(LucideIcons.building, 'Tenant Organization', company?.name.toUpperCase() ?? 'ORGANIZATION'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Navigation Actions
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(LucideIcons.calendarDays, color: AppColors.primary),
                    title: const Text('Leave Management'),
                    trailing: const Icon(LucideIcons.chevronRight, size: 18),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const LeavesScreen()),
                      );
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(LucideIcons.receipt, color: AppColors.accent),
                    title: const Text('My Payslips & Salary'),
                    trailing: const Icon(LucideIcons.chevronRight, size: 18),
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Viewing issued payslips')),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Logout Button
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.surfaceLight,
                foregroundColor: AppColors.error,
              ),
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Sign Out'),
                    content: const Text('Are you sure you want to sign out from your employee account?'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Sign Out', style: TextStyle(color: AppColors.error)),
                      ),
                    ],
                  ),
                );

                if (confirm == true) {
                  ref.read(authStateProvider.notifier).logout();
                }
              },
              icon: const Icon(LucideIcons.logOut, size: 18),
              label: const Text('Sign Out'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.textMuted),
        const SizedBox(width: 12),
        Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
        const Spacer(),
        Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      ],
    );
  }
}
