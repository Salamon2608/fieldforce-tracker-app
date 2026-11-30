import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/kpi_summary_model.dart';
import '../../data/models/kpi_task_model.dart';
import '../../data/repositories/kpi_repository.dart';

final kpiRepositoryProvider = Provider<KpiRepository>((ref) => KpiRepository());

final kpiSelectedPeriodProvider = StateProvider<String>((ref) {
  final now = DateTime.now();
  return '${now.year}-${now.month.toString().padLeft(2, '0')}';
});

final kpiSummaryProvider = FutureProvider.autoDispose<KpiSummaryModel?>((ref) async {
  final repo = ref.watch(kpiRepositoryProvider);
  final period = ref.watch(kpiSelectedPeriodProvider);
  return await repo.getMySummary(period: period);
});

final kpiTaskFilterProvider = StateProvider<String>((ref) => 'all');

final kpiTasksProvider = FutureProvider.autoDispose<List<KpiTaskModel>>((ref) async {
  final repo = ref.watch(kpiRepositoryProvider);
  final filter = ref.watch(kpiTaskFilterProvider);
  final period = ref.watch(kpiSelectedPeriodProvider);
  return await repo.getMyTasks(status: filter, period: period);
});

class KpiProgressState {
  final bool isLoading;
  final String? errorMessage;
  final bool isSuccess;

  const KpiProgressState({
    this.isLoading = false,
    this.errorMessage,
    this.isSuccess = false,
  });

  KpiProgressState copyWith({
    bool? isLoading,
    String? errorMessage,
    bool? isSuccess,
  }) {
    return KpiProgressState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
      isSuccess: isSuccess ?? this.isSuccess,
    );
  }
}

class KpiProgressNotifier extends StateNotifier<KpiProgressState> {
  final KpiRepository _repo;
  final Ref _ref;

  KpiProgressNotifier(this._repo, this._ref) : super(const KpiProgressState());

  Future<bool> updateProgress(
    int id, {
    required int progressPercentage,
    String? notes,
    String? status,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null, isSuccess: false);
    try {
      final success = await _repo.updateTaskProgress(
        id,
        progressPercentage: progressPercentage,
        notes: notes,
        status: status,
      );
      state = state.copyWith(isLoading: false, isSuccess: success);
      if (success) {
        _ref.invalidate(kpiTasksProvider);
        _ref.invalidate(kpiSummaryProvider);
      }
      return success;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
      return false;
    }
  }

  void reset() {
    state = const KpiProgressState();
  }
}

final kpiProgressProvider =
    StateNotifierProvider.autoDispose<KpiProgressNotifier, KpiProgressState>((ref) {
  final repo = ref.watch(kpiRepositoryProvider);
  return KpiProgressNotifier(repo, ref);
});

