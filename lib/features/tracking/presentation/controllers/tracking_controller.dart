import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_client.dart';
import '../../../../core/api/api_endpoints.dart';
import '../../../../core/utils/location_service.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../data/models/tracking_models.dart';

/// Provider for current employee's tracking configuration and today's summary stats
final trackingStatusProvider =
    FutureProvider.autoDispose<TrackingMyStatus?>((ref) async {
  try {
    final dio = ApiClient().dio;
    final res = await dio.get(ApiEndpoints.trackingMyStatus);

    if (res.data is Map && res.data['success'] == true && res.data['data'] != null) {
      return TrackingMyStatus.fromJson(res.data['data'] as Map<String, dynamic>);
    }
  } catch (_) {}
  return null;
});

/// Selected date filter for timeline (YYYY-MM-DD)
final trackingTimelineDateProvider = StateProvider.autoDispose<String>((ref) {
  final now = DateTime.now();
  final y = now.year.toString().padLeft(4, '0');
  final m = now.month.toString().padLeft(2, '0');
  final d = now.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
});

/// Provider for daily breadcrumb route and dwell stops
final trackingTimelineProvider =
    FutureProvider.autoDispose<TrackingTimeline?>((ref) async {
  final authState = ref.watch(authStateProvider);
  final empId = authState.employee?.id ?? 0;
  if (empId == 0) return null;

  final date = ref.watch(trackingTimelineDateProvider);

  try {
    final dio = ApiClient().dio;
    final res = await dio.get(ApiEndpoints.trackingTimeline(empId, date));

    if (res.data is Map && res.data['success'] == true && res.data['data'] != null) {
      final data = res.data['data'] as Map<String, dynamic>;
      final timelineMap = data['timeline'] as Map<String, dynamic>? ?? data;
      return TrackingTimeline.fromJson(timelineMap);
    }
  } catch (_) {}
  return null;
});

/// Active state of live real-time pinging
final isLiveTrackingActiveProvider = StateProvider<bool>((ref) => false);

/// Last successful ping result
final lastPingResponseProvider = StateProvider<TrackingPingResponse?>((ref) => null);

/// Service for recording location pings
class LiveTrackingService {
  static Timer? _trackingTimer;

  /// Send an immediate single GPS ping
  static Future<TrackingPingResponse?> sendPing([dynamic ref, String? customAddress]) async {
    final position = await LocationService.getCurrentPosition();
    if (position == null) return null;

    final nowIso = DateTime.now().toUtc().toIso8601String();
    final speedKmh = position.speed > 0 ? (position.speed * 3.6) : 0.0;
    final isMoving = speedKmh > 2.0;

    final payload = {
      'latitude': position.latitude,
      'longitude': position.longitude,
      'accuracy': position.accuracy,
      'speed': speedKmh,
      'heading': position.heading,
      'altitude': position.altitude,
      'battery_percentage': 85,
      'is_charging': false,
      'activity_type': isMoving ? 'in_vehicle' : 'still',
      'address': customAddress ?? 'Live Field Coordinate',
      'recorded_at': nowIso,
    };

    try {
      final dio = ApiClient().dio;
      final res = await dio.post(
        ApiEndpoints.trackingPing,
        data: payload,
      );

      if (res.data is Map && res.data['success'] == true) {
        final data = res.data['data'] as Map<String, dynamic>? ?? {};
        final pingRes = TrackingPingResponse.fromJson(data);
        if (ref != null) {
          try {
            ref.read(lastPingResponseProvider.notifier).state = pingRes;
            ref.invalidate(trackingStatusProvider);
            ref.invalidate(trackingTimelineProvider);
          } catch (_) {
            // Ref / widget already disposed
          }
        }
        return pingRes;
      }
    } catch (_) {}
    return null;
  }

  /// Start periodic background/timer pinging
  static void startPeriodicTracking(dynamic ref, {int intervalSeconds = 30}) {
    _trackingTimer?.cancel();
    try {
      ref.read(isLiveTrackingActiveProvider.notifier).state = true;
    } catch (_) {}

    // Send immediate ping first
    sendPing(ref);

    // Schedule periodic pings
    _trackingTimer = Timer.periodic(Duration(seconds: intervalSeconds), (_) {
      try {
        final isActive = ref.read(isLiveTrackingActiveProvider);
        if (!isActive) {
          stopPeriodicTracking();
          return;
        }
        sendPing(ref);
      } catch (_) {
        // Widget or ref was disposed while timer was running
        stopPeriodicTracking();
      }
    });
  }

  /// Stop periodic pinging
  static void stopPeriodicTracking([dynamic ref]) {
    _trackingTimer?.cancel();
    _trackingTimer = null;
    if (ref != null) {
      try {
        ref.read(isLiveTrackingActiveProvider.notifier).state = false;
      } catch (_) {}
    }
  }
}
