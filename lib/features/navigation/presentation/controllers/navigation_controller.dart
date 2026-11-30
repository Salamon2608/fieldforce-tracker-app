import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_client.dart';
import '../../../../core/api/api_endpoints.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../data/models/navigation_model.dart';

final navigationProvider = FutureProvider.autoDispose<NavigationModel?>((ref) async {
  try {
    final dio = ApiClient().dio;
    final res = await dio.get(ApiEndpoints.navigation);
    if (res.data is Map && res.data['success'] == true && res.data['navigation'] != null) {
      final navMap = res.data['navigation'] as Map<String, dynamic>;
      await SecureStorageService.saveNavigation(navMap);
      return NavigationModel.fromJson(navMap);
    }
  } catch (e) {
    // If navigation endpoint fails, check cached navigation
    final cached = await SecureStorageService.getNavigation();
    if (cached != null) {
      return NavigationModel.fromJson(cached);
    }
  }
  return null;
});
