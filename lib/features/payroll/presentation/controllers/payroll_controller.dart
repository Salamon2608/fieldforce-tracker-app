import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/payslip_model.dart';
import '../../data/models/salary_advance_model.dart';
import '../../data/repositories/payroll_repository.dart';

final payrollRepositoryProvider = Provider<PayrollRepository>((ref) => PayrollRepository());

final selectedYearProvider = StateProvider<int>((ref) => DateTime.now().year);

final payslipsProvider = FutureProvider.autoDispose<List<PayslipModel>>((ref) async {
  final repo = ref.watch(payrollRepositoryProvider);
  final year = ref.watch(selectedYearProvider);
  return await repo.getMyPayslips(year: year);
});

final advancesProvider = FutureProvider.autoDispose<List<SalaryAdvanceModel>>((ref) async {
  final repo = ref.watch(payrollRepositoryProvider);
  return await repo.getMyAdvances();
});

class RequestAdvanceState {
  final bool isLoading;
  final String? errorMessage;
  final SalaryAdvanceModel? successResult;

  const RequestAdvanceState({
    this.isLoading = false,
    this.errorMessage,
    this.successResult,
  });

  RequestAdvanceState copyWith({
    bool? isLoading,
    String? errorMessage,
    SalaryAdvanceModel? successResult,
  }) {
    return RequestAdvanceState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
      successResult: successResult ?? this.successResult,
    );
  }
}

class RequestAdvanceNotifier extends StateNotifier<RequestAdvanceState> {
  final PayrollRepository _repo;
  final Ref _ref;

  RequestAdvanceNotifier(this._repo, this._ref) : super(const RequestAdvanceState());

  Future<bool> submitRequest({
    required double amount,
    required String reason,
    required int installments,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final advance = await _repo.requestAdvance(
        amount: amount,
        reason: reason,
        installments: installments,
      );
      state = RequestAdvanceState(successResult: advance);
      _ref.invalidate(advancesProvider);
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
      return false;
    }
  }

  void reset() {
    state = const RequestAdvanceState();
  }
}

final requestAdvanceProvider =
    StateNotifierProvider.autoDispose<RequestAdvanceNotifier, RequestAdvanceState>((ref) {
  final repo = ref.watch(payrollRepositoryProvider);
  return RequestAdvanceNotifier(repo, ref);
});

