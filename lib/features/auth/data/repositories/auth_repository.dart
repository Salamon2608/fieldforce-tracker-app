import 'package:dio/dio.dart';
import '../../../../core/api/api_client.dart';
import '../../../../core/api/api_endpoints.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../models/auth_models.dart';

class AuthRepository {
  final Dio _dio = ApiClient().dio;

  /// Universal Mobile Login (Multi-Tenant SaaS Auto-Discovery)
  /// Automatically resolves tenant workspace, returns bearer token, and configures dynamic base URL.
  Future<Map<String, dynamic>> login({
    required String identifier,
    required String password,
    String? workspace,
  }) async {
    final cleanIdentifier = identifier.trim();

    // 1. First, attempt Zero-Subdomain Universal Login on Central Domain
    final centralEndpoints = [
      ApiEndpoints.universalMobileLogin,
      ApiEndpoints.universalLogin,
    ];

    for (final endpoint in centralEndpoints) {
      try {
        final response = await _dio.post(
          endpoint,
          data: {
            'identifier': cleanIdentifier,
            'password': password,
            if (workspace != null && workspace.trim().isNotEmpty) 'workspace': workspace.trim(),
            'device_name': 'GoldenEye Employee Mobile App',
          },
          options: Options(
            headers: {
              'Authorization': null,
            },
          ),
        );

        final data = response.data;
        if (data is Map && (data['success'] == true || data['token'] != null)) {
          return await _processSuccessfulAuth(data);
        }
      } on DioException catch (e) {
        if (e.response != null && e.response!.statusCode == 401) {
          final msg = e.response!.data?['message']?.toString() ?? '';
          if (msg.isNotEmpty && !msg.toLowerCase().contains('unauthenticated')) {
            throw Exception(msg);
          }
        } else if (e.response != null && e.response!.statusCode == 403) {
          final msg = e.response!.data?['message']?.toString();
          if (msg != null && msg.isNotEmpty) {
            throw Exception(msg);
          }
        }
      } catch (_) {}
    }

    // 2. Second, attempt Central Workspace Auto-Discovery (/central/auth)
    final discoveredBaseUrl = await _discoverWorkspaceFromCentral(cleanIdentifier, password);

    // 3. Dynamic candidate workspaces (Strictly zero hardcoding)
    final candidateWorkspaces = <String>[];

    // Priority A: Explicit company code or domain provided by user
    if (workspace != null && workspace.trim().isNotEmpty) {
      final cleanWs = workspace.trim().toLowerCase();
      final wsUrl = cleanWs.contains('://')
          ? cleanWs
          : 'https://$cleanWs.flexiq.work/api/v1';
      candidateWorkspaces.add(wsUrl);
    }

    // Priority B: Dynamically discovered workspace from Central Auth
    if (discoveredBaseUrl != null && !candidateWorkspaces.contains(discoveredBaseUrl)) {
      candidateWorkspaces.add(discoveredBaseUrl);
    }

    // Priority C: Previously remembered workspace from local storage
    final savedBaseUrl = await SecureStorageService.getApiBaseUrl();
    if (savedBaseUrl != null &&
        savedBaseUrl.isNotEmpty &&
        savedBaseUrl != ApiEndpoints.centralBaseUrl &&
        !candidateWorkspaces.contains(savedBaseUrl)) {
      candidateWorkspaces.add(savedBaseUrl);
    }

    // Priority D: If user typed an email with a custom company subdomain (e.g. user@tenant.flexiq.work)
    if (cleanIdentifier.contains('@')) {
      final domainPart = cleanIdentifier.split('@').last.toLowerCase();
      if (domainPart.endsWith('.flexiq.work')) {
        final candidate = 'https://$domainPart/api/v1';
        if (!candidateWorkspaces.contains(candidate)) {
          candidateWorkspaces.add(candidate);
        }
      }
    }

    String? lastErrorMessage;

    for (final workspaceBaseUrl in candidateWorkspaces) {
      try {
        final response = await _dio.post(
          '$workspaceBaseUrl/login',
          data: {
            'email': cleanIdentifier,
            'password': password,
          },
          options: Options(
            headers: {
              'Authorization': null,
            },
          ),
        );

        final data = response.data;
        if (data is Map && data['success'] == true) {
          // Resolved successfully to this workspace!
          final uri = Uri.parse(workspaceBaseUrl);
          data['api_base_url'] = workspaceBaseUrl;
          data['tenant_domain'] = uri.host;
          data['http_header'] = {'key': 'X-Tenant', 'value': uri.host};

          return await _processSuccessfulAuth(data);
        }
      } on DioException catch (e) {
        if (e.response != null) {
          final resData = e.response!.data;
          if (resData is Map && resData.containsKey('message')) {
            lastErrorMessage = resData['message'].toString();
          }
          if (e.response!.statusCode == 403) {
            throw Exception('Account or workspace suspended. Contact your administrator.');
          }
        }
      } catch (e) {
        lastErrorMessage = e.toString().replaceFirst('Exception: ', '');
      }
    }

    throw Exception(
      lastErrorMessage ?? 'Invalid email, mobile number, or password.',
    );
  }

  /// Automatically discovers which tenant workspace an employee belongs to via Central Auth
  Future<String?> _discoverWorkspaceFromCentral(String identifier, String password) async {
    try {
      final pageRes = await _dio.get(
        'https://flexiq.work/login',
        options: Options(responseType: ResponseType.plain),
      );
      final html = pageRes.data.toString();
      final match = RegExp(r'<meta\s+name=["\x27]csrf-token["\x27]\s+content=["\x27]([^"\x27]+)["\x27]').firstMatch(html);
      final csrfToken = match?.group(1);

      final reqHeaders = <String, dynamic>{
        'X-Requested-With': 'XMLHttpRequest',
      };
      if (csrfToken != null) {
        reqHeaders['X-CSRF-TOKEN'] = csrfToken;
      }

      final authRes = await _dio.post(
        'https://flexiq.work/central/auth',
        data: {
          'email': identifier,
          'password': password,
        },
        options: Options(headers: reqHeaders),
      );

      final data = authRes.data;
      if (data is Map) {
        final redirect = data['redirect']?.toString();
        if (redirect != null && redirect.isNotEmpty) {
          final uri = Uri.parse(redirect);
          return 'https://${uri.host}/api/v1';
        }
      }
    } catch (_) {}
    return null;
  }

  Future<Map<String, dynamic>> _processSuccessfulAuth(Map<dynamic, dynamic> data) async {
    final token = data['token'] as String;
    final user = data['user'] as Map<String, dynamic>;
    final employee = data['employee'] as Map<String, dynamic>?;
    final company = data['company'] as Map<String, dynamic>?;

    // Check if employee profile is attached
    if (employee == null) {
      throw Exception(
        'Access Restricted: Your account does not have an active employee profile. Contact your administrator.',
      );
    }

    // Configure dynamic workspace endpoints & headers
    if (data['api_base_url'] != null) {
      await SecureStorageService.saveApiBaseUrl(data['api_base_url'] as String);
    }
    if (data['tenant_domain'] != null) {
      await SecureStorageService.saveTenantDomain(data['tenant_domain'] as String);
    }
    if (data['http_header'] != null && data['http_header'] is Map) {
      final headerMap = data['http_header'] as Map;
      if (headerMap['key'] != null && headerMap['value'] != null) {
        await SecureStorageService.saveTenantHeader({
          headerMap['key'].toString(): headerMap['value'].toString(),
        });
      }
    }

    // Cache dynamic navigation if provided in universal login response
    if (data['navigation'] != null && data['navigation'] is Map) {
      await SecureStorageService.saveNavigation(
        Map<String, dynamic>.from(data['navigation'] as Map),
      );
    }

    // Save session locally
    await SecureStorageService.saveToken(token);
    await SecureStorageService.saveUser(user);
    await SecureStorageService.saveEmployee(employee);
    if (company != null) {
      await SecureStorageService.saveCompany(company);
    }

    return {
      'user': UserModel.fromJson(user),
      'employee': EmployeeModel.fromJson(employee),
      'company': company != null ? CompanyModel.fromJson(company) : null,
      'token': token,
    };
  }

  Future<void> logout() async {
    try {
      await _dio.post(ApiEndpoints.logout);
    } catch (_) {
      // Even if API logout fails, clear local tokens
    } finally {
      await SecureStorageService.clearAll();
    }
  }
}
