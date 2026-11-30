import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  static const _storage = FlutterSecureStorage();

  static const String _tokenKey = 'auth_token';
  static const String _userKey = 'user_data';
  static const String _employeeKey = 'employee_data';
  static const String _companyKey = 'company_data';
  static const String _apiBaseUrlKey = 'api_base_url';
  static const String _tenantDomainKey = 'tenant_domain';
  static const String _tenantHeaderKey = 'tenant_header';
  static const String _navigationKey = 'navigation_cache';

  // Synchronous cache for fast access (defaults to Central Platform URL before login)
  static String _currentBaseUrl = 'https://flexiq.work/api/v1';
  static String? _currentTenantDomain;
  static Map<String, String>? _currentTenantHeader;

  static String get currentBaseUrl => _currentBaseUrl;
  static String? get currentTenantDomain => _currentTenantDomain;
  static Map<String, String>? get currentTenantHeader => _currentTenantHeader;

  /// Initialize cached values on app startup
  static Future<void> init() async {
    final storedBaseUrl = await _storage.read(key: _apiBaseUrlKey);
    if (storedBaseUrl != null && storedBaseUrl.isNotEmpty) {
      _currentBaseUrl = storedBaseUrl;
    }
    _currentTenantDomain = await _storage.read(key: _tenantDomainKey);
    final rawHeader = await _storage.read(key: _tenantHeaderKey);
    if (rawHeader != null) {
      try {
        _currentTenantHeader = Map<String, String>.from(jsonDecode(rawHeader));
      } catch (_) {}
    }
  }

  // API Base URL
  static Future<void> saveApiBaseUrl(String url) async {
    _currentBaseUrl = url;
    await _storage.write(key: _apiBaseUrlKey, value: url);
  }

  static Future<String?> getApiBaseUrl() async {
    final url = await _storage.read(key: _apiBaseUrlKey);
    if (url != null && url.isNotEmpty) {
      _currentBaseUrl = url;
    }
    return url;
  }

  // Tenant Domain
  static Future<void> saveTenantDomain(String domain) async {
    _currentTenantDomain = domain;
    await _storage.write(key: _tenantDomainKey, value: domain);
  }

  static Future<String?> getTenantDomain() async {
    final domain = await _storage.read(key: _tenantDomainKey);
    if (domain != null) {
      _currentTenantDomain = domain;
    }
    return domain;
  }

  // Tenant HTTP Header
  static Future<void> saveTenantHeader(Map<String, String> header) async {
    _currentTenantHeader = header;
    await _storage.write(key: _tenantHeaderKey, value: jsonEncode(header));
  }

  static Future<Map<String, String>?> getTenantHeader() async {
    final raw = await _storage.read(key: _tenantHeaderKey);
    if (raw == null) return null;
    try {
      _currentTenantHeader = Map<String, String>.from(jsonDecode(raw));
      return _currentTenantHeader;
    } catch (_) {
      return null;
    }
  }

  // Navigation Cache
  static Future<void> saveNavigation(Map<String, dynamic> nav) async {
    await _storage.write(key: _navigationKey, value: jsonEncode(nav));
  }

  static Future<Map<String, dynamic>?> getNavigation() async {
    final raw = await _storage.read(key: _navigationKey);
    if (raw == null) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  // Token
  static Future<void> saveToken(String token) async {
    await _storage.write(key: _tokenKey, value: token);
  }

  static Future<String?> getToken() async {
    return await _storage.read(key: _tokenKey);
  }

  // User
  static Future<void> saveUser(Map<String, dynamic> user) async {
    await _storage.write(key: _userKey, value: jsonEncode(user));
  }

  static Future<Map<String, dynamic>?> getUser() async {
    final raw = await _storage.read(key: _userKey);
    if (raw == null) return null;
    return jsonDecode(raw) as Map<String, dynamic>;
  }

  // Employee
  static Future<void> saveEmployee(Map<String, dynamic> employee) async {
    await _storage.write(key: _employeeKey, value: jsonEncode(employee));
  }

  static Future<Map<String, dynamic>?> getEmployee() async {
    final raw = await _storage.read(key: _employeeKey);
    if (raw == null) return null;
    return jsonDecode(raw) as Map<String, dynamic>;
  }

  // Company
  static Future<void> saveCompany(Map<String, dynamic> company) async {
    await _storage.write(key: _companyKey, value: jsonEncode(company));
  }

  static Future<Map<String, dynamic>?> getCompany() async {
    final raw = await _storage.read(key: _companyKey);
    if (raw == null) return null;
    return jsonDecode(raw) as Map<String, dynamic>;
  }

  // Clear all
  static Future<void> clearAll() async {
    _currentBaseUrl = 'https://flexiq.work/api/v1';
    _currentTenantDomain = null;
    _currentTenantHeader = null;
    await _storage.deleteAll();
  }
}


