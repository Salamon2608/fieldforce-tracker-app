import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import 'package:cookie_jar/cookie_jar.dart';
import '../storage/secure_storage_service.dart';
import 'adapter_stub.dart' if (dart.library.js_interop) 'adapter_web.dart';

class ApiClient {
  static final ApiClient _instance = ApiClient._internal();
  factory ApiClient() => _instance;

  late final Dio dio;
  void Function()? onUnauthorized;

  ApiClient._internal() {
    dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    if (kIsWeb) {
      // In Web browsers, send cookies & session credentials with cross-origin requests
      configureBrowserAdapter(dio);
    } else {
      // In Mobile / Desktop, use CookieJar to persist session cookies
      dio.interceptors.add(CookieManager(CookieJar()));
    }

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await SecureStorageService.getToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
            options.headers['X-API-KEY'] = token;
          }
          final tenantDomain = SecureStorageService.currentTenantDomain;
          if (tenantDomain != null && tenantDomain.isNotEmpty) {
            options.headers['X-Tenant'] = tenantDomain;
          }
          final tenantHeader = SecureStorageService.currentTenantHeader;
          if (tenantHeader != null) {
            tenantHeader.forEach((key, value) {
              options.headers[key] = value;
            });
          }
          if (kDebugMode) {
            print('[DIO REQUEST] ${options.method} -> ${options.uri}');
          }
          return handler.next(options);
        },
        onResponse: (response, handler) {
          if (kDebugMode) {
            print('[DIO RESPONSE] ${response.statusCode} <- ${response.requestOptions.uri}');
          }
          return handler.next(response);
        },
        onError: (DioException error, handler) async {
          if (kDebugMode) {
            print('[DIO ERROR] ${error.response?.statusCode}: ${error.message}');
          }
          return handler.next(error);
        },
      ),
    );
  }
}
