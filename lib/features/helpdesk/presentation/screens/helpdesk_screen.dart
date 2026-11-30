import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../controllers/helpdesk_controller.dart';
import '../widgets/ticket_card.dart';
import '../widgets/create_ticket_dialog.dart';
import '../widgets/ticket_detail_sheet.dart';

class HelpdeskScreen extends ConsumerWidget {
  const HelpdeskScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ticketsAsync = ref.watch(helpTicketsProvider);
    final selectedFilter = ref.watch(helpTicketStatusFilterProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(LucideIcons.headphones, color: AppColors.primary, size: 22),
            SizedBox(width: 10),
            Text('Help & Support', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.refreshCw, size: 20),
            tooltip: 'Refresh tickets',
            onPressed: () => ref.invalidate(helpTicketsProvider),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(LucideIcons.plus, size: 20),
        label: const Text('Raise Ticket', style: TextStyle(fontWeight: FontWeight.bold)),
        onPressed: () => CreateTicketDialog.show(context),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(helpTicketsProvider);
        },
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          children: [
            // Status Summary Metrics Card
            ticketsAsync.maybeWhen(
              data: (tickets) {
                final total = tickets.length;
                final open = tickets.where((t) => t.isOpen).length;
                final inProgress = tickets.where((t) => t.isInProgress).length;
                final resolved = tickets.where((t) => t.isResolved).length;

                return Container(
                  padding: const EdgeInsets.all(16),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      _buildMetricItem('Total', '$total', AppColors.textPrimary, LucideIcons.layers),
                      _buildDivider(),
                      _buildMetricItem('Open', '$open', AppColors.warning, LucideIcons.alertCircle),
                      _buildDivider(),
                      _buildMetricItem('In Progress', '$inProgress', AppColors.primary, LucideIcons.clock),
                      _buildDivider(),
                      _buildMetricItem('Resolved', '$resolved', AppColors.success, LucideIcons.checkCircle2),
                    ],
                  ),
                );
              },
              orElse: () => const SizedBox.shrink(),
            ),

            // Filter Chips Bar
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(bottom: 16),
              child: Row(
                children: [
                  _buildFilterChip(ref, 'all', 'All Tickets', selectedFilter),
                  const SizedBox(width: 8),
                  _buildFilterChip(ref, 'open', 'Open', selectedFilter),
                  const SizedBox(width: 8),
                  _buildFilterChip(ref, 'in_progress', 'In Progress', selectedFilter),
                  const SizedBox(width: 8),
                  _buildFilterChip(ref, 'resolved', 'Resolved', selectedFilter),
                  const SizedBox(width: 8),
                  _buildFilterChip(ref, 'closed', 'Closed', selectedFilter),
                ],
              ),
            ),

            // Ticket List
            ticketsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (err, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 36),
                  child: Column(
                    children: [
                      const Icon(LucideIcons.alertCircle, color: AppColors.error, size: 40),
                      const SizedBox(height: 12),
                      Text('Error loading tickets: $err', style: const TextStyle(color: AppColors.error)),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: () => ref.invalidate(helpTicketsProvider),
                        child: const Text('Try Again'),
                      ),
                    ],
                  ),
                ),
              ),
              data: (tickets) {
                if (tickets.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 48),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(LucideIcons.headphones, color: AppColors.primary, size: 48),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'No Support Tickets Found',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Need help with payroll, attendance, leave, or IT?\nRaise a ticket and our support team will help you.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4),
                          ),
                          const SizedBox(height: 24),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                            ),
                            onPressed: () => CreateTicketDialog.show(context),
                            icon: const Icon(LucideIcons.plus, size: 18),
                            label: const Text('Raise a Ticket'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return Column(
                  children: tickets.map((t) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: TicketCard(
                        ticket: t,
                        onTap: () => TicketDetailSheet.show(context, t),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
            const SizedBox(height: 80), // Room for FAB
          ],
        ),
      ),
    );
  }

  Widget _buildMetricItem(String label, String value, Color color, IconData icon) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return Container(
      width: 1,
      height: 36,
      color: AppColors.border,
      margin: const EdgeInsets.symmetric(horizontal: 4),
    );
  }

  Widget _buildFilterChip(WidgetRef ref, String key, String label, String selectedKey) {
    final isSelected = key == selectedKey;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        color: isSelected ? Colors.white : AppColors.textSecondary,
      ),
      selectedColor: AppColors.primary,
      backgroundColor: AppColors.surface,
      side: BorderSide(color: isSelected ? AppColors.primary : AppColors.border),
      onSelected: (val) {
        if (val) {
          ref.read(helpTicketStatusFilterProvider.notifier).state = key;
        }
      },
    );
  }
}
