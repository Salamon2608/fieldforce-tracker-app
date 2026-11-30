import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_client.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../data/models/auth_models.dart';
import '../../data/repositories/auth_repository.dart';

enum AuthStatus { initial, authenticated, unauthenticated, loading }

class AuthState {
  final AuthStatus status;
  final UserModel? user;
  final EmployeeModel? employee;
  final CompanyModel? company;
  final String? errorMessage;

  const AuthState({
    required this.status,
    this.user,
    this.employee,
    this.company,
    this.errorMessage,
  });

  factory AuthState.initial() => const AuthState(status: AuthStatus.initial);

  AuthState copyWith({
    AuthStatus? status,
    UserModel? user,
    EmployeeModel? employee,
    CompanyModel? company,
    String? errorMessage,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: user ?? this.user,
      employee: employee ?? this.employee,
      company: company ?? this.company,
      errorMessage: errorMessage,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _repo;

  AuthNotifier(this._repo) : super(AuthState.initial()) {
    checkAuthBootstrap();
  }

  Future<void> checkAuthBootstrap() async {
    final token = await SecureStorageService.getToken();
    final userMap = await SecureStorageService.getUser();
    final employeeMap = await SecureStorageService.getEmployee();
    final companyMap = await SecureStorageService.getCompany();

    if (token != null && employeeMap != null && userMap != null) {
      state = state.copyWith(
        status: AuthStatus.authenticated,
        user: UserModel.fromJson(userMap),
        employee: EmployeeModel.fromJson(employeeMap),
        company: companyMap != null ? CompanyModel.fromJson(companyMap) : null,
      );
    } else {
      state = state.copyWith(status: AuthStatus.unauthenticated);
    }
  }

  Future<bool> login(String identifier, String password, [String? workspace]) async {
    state = state.copyWith(status: AuthStatus.loading, errorMessage: null);
    try {
      final res = await _repo.login(
        identifier: identifier,
        password: password,
        workspace: workspace,
      );
      state = state.copyWith(
        status: AuthStatus.authenticated,
        user: res['user'] as UserModel,
        employee: res['employee'] as EmployeeModel,
        company: res['company'] as CompanyModel?,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
      return false;
    }
  }

  Future<void> logout() async {
    await _repo.logout();
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  void handleUnauthorized() {
    state = const AuthState(status: AuthStatus.unauthenticated);
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) => AuthRepository());

final authStateProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final repo = ref.watch(authRepositoryProvider);
  final notifier = AuthNotifier(repo);
  ApiClient().onUnauthorized = () {
    notifier.handleUnauthorized();
  };
  return notifier;
});
