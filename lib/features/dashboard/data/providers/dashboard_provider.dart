import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_client.dart';
import '../../../../core/api/api_endpoints.dart';
import '../models/dashboard_data.dart';

final dashboardSummaryProvider = FutureProvider.autoDispose<DashboardData>((ref) async {
  final dio = ApiClient().dio;
  final response = await dio.get(ApiEndpoints.dashboardSummary);
  if (response.data['success'] == true) {
    return DashboardData.fromJson(response.data['data']);
  }
  throw Exception('Failed to load dashboard summary');
});

