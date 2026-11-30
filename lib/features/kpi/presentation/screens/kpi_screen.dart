import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../controllers/kpi_controller.dart';
import '../widgets/kpi_score_gauge.dart';
import '../widgets/kpi_metrics_card.dart';
import '../widgets/kpi_task_card.dart';

class KpiScreen extends ConsumerWidget {
  const KpiScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(kpiSummaryProvider);
    final tasksAsync = ref.watch(kpiTasksProvider);
    final selectedPeriod = ref.watch(kpiSelectedPeriodProvider);
    final currentFilter = ref.watch(kpiTaskFilterProvider);

    final List<String> periodOptions = [
      '2026-11',
      '2026-10',
      '2026-09',
      '2026-08',
    ];

    final filters = [
      {'key': 'all', 'label': 'All'},
      {'key': 'in_progress', 'label': 'In Progress'},
      {'key': 'completed', 'label': 'Completed'},
      {'key': 'pending', 'label': 'Pending'},
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('My KPI Score'),
        actions: [
          // Period Selector Dropdown
          Container(
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.border),
            ),
            child: DropdownButton<String>(
              value: periodOptions.contains(selectedPeriod) ? selectedPeriod : periodOptions.first,
              dropdownColor: AppColors.surface,
              underline: const SizedBox(),
              icon: const Icon(LucideIcons.chevronDown, size: 14, color: AppColors.primary),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
              items: periodOptions.map((period) {
                return DropdownMenuItem<String>(
                  value: period,
                  child: Text(period),
                );
              }).toList(),
              onChanged: (val) {
                if (val != null) {
                  ref.read(kpiSelectedPeriodProvider.notifier).state = val;
                }
              },
            ),
          ),
          IconButton(
            icon: const Icon(LucideIcons.refreshCw, size: 18),
            tooltip: 'Refresh KPI',
            onPressed: () {
              ref.invalidate(kpiSummaryProvider);
              ref.invalidate(kpiTasksProvider);
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(kpiSummaryProvider);
          ref.invalidate(kpiTasksProvider);
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // ── 1. KPI SCORECARD GAUGE ──────────────────────────────────────
            summaryAsync.when(
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (err, _) => Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text('Unable to load scorecard: $err', style: const TextStyle(fontSize: 12)),
              ),
              data: (summary) {
                if (summary == null) {
                  return const SizedBox();
                }
                return Column(
                  children: [
                    KpiScoreGauge(scoreCard: summary.scoreCard, period: summary.period),
                    const SizedBox(height: 18),
                    KpiMetricsCard(overview: summary.tasksOverview),
                  ],
                );
              },
            ),
            const SizedBox(height: 24),

            // ── 2. KPI TASKS SECTION ─────────────────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'My KPI Deliverables',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                Text(
                  'Period: $selectedPeriod',
                  style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Filter Chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: filters.map((f) {
                  final isSelected = currentFilter == f['key'];
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(
                        f['label']!,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          color: isSelected ? Colors.white : AppColors.textSecondary,
                        ),
                      ),
                      selected: isSelected,
                      selectedColor: AppColors.primary,
                      backgroundColor: AppColors.surface,
                      side: BorderSide(
                        color: isSelected ? AppColors.primary : AppColors.border,
                      ),
                      onSelected: (selected) {
                        if (selected) {
                          ref.read(kpiTaskFilterProvider.notifier).state = f['key']!;
                        }
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 14),

            // Tasks List
            tasksAsync.when(
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (err, _) => Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text('Error loading tasks: $err', style: const TextStyle(fontSize: 12)),
              ),
              data: (tasks) {
                if (tasks.isEmpty) {
                  return Container(
                    padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(LucideIcons.target, size: 32, color: AppColors.primary),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'No KPI Tasks Assigned',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'No KPI deliverables are scheduled under the "$currentFilter" filter for $selectedPeriod.',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                            height: 1.4,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                }

                return Column(
                  children: tasks.map((task) => KpiTaskCard(task: task)).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

