import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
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

/// Active state of live real-time pinging - DEFAULT TRUE (Mandatory by company policy)
final isLiveTrackingActiveProvider = StateProvider<bool>((ref) => true);

/// State of device GPS / Location service (true = active, false = turned off by user)
final isGpsEnabledProvider = StateProvider<bool>((ref) => true);

/// Error message when GPS is disabled or permission denied
final gpsErrorMessageProvider = StateProvider<String?>((ref) => null);

/// Last successful ping result
final lastPingResponseProvider = StateProvider<TrackingPingResponse?>((ref) => null);

/// Service for recording location pings in foreground & background
class LiveTrackingService {
  static Timer? _trackingTimer;
  static StreamSubscription<Position>? _positionSubscription;
  static DateTime? _lastPingSentAt;
  static bool _isCurrentlyPinging = false;

  /// Check GPS health and update providers
  static Future<bool> checkGpsStatus([dynamic ref]) async {
    final serviceEnabled = await LocationService.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (ref != null) {
        try {
          ref.read(isGpsEnabledProvider.notifier).state = false;
          ref.read(gpsErrorMessageProvider.notifier).state =
              'GPS Location is turned off. Please turn on device GPS to continue tracking.';
        } catch (_) {}
      }
      return false;
    }

    final hasPerm = await LocationService.hasPermission();
    if (!hasPerm) {
      if (ref != null) {
        try {
          ref.read(isGpsEnabledProvider.notifier).state = false;
          ref.read(gpsErrorMessageProvider.notifier).state =
              'Location permission is required for live tracking.';
        } catch (_) {}
      }
      return false;
    }

    if (ref != null) {
      try {
        ref.read(isGpsEnabledProvider.notifier).state = true;
        ref.read(gpsErrorMessageProvider.notifier).state = null;
      } catch (_) {}
    }
    return true;
  }

  /// Send a ping using an already-acquired Position
  static Future<TrackingPingResponse?> _sendPositionPing(
    Position position, [
    dynamic ref,
    String? customAddress,
  ]) async {
    if (_isCurrentlyPinging) return null;
    _isCurrentlyPinging = true;

    try {
      if (ref != null) {
        try {
          ref.read(isGpsEnabledProvider.notifier).state = true;
          ref.read(gpsErrorMessageProvider.notifier).state = null;
        } catch (_) {}
      }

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

      final dio = ApiClient().dio;
      final res = await dio.post(
        ApiEndpoints.trackingPing,
        data: payload,
      );

      _lastPingSentAt = DateTime.now();

      if (res.data is Map && res.data['success'] == true) {
        final data = res.data['data'] as Map<String, dynamic>? ?? {};
        final pingRes = TrackingPingResponse.fromJson(data);
        if (ref != null) {
          try {
            ref.read(lastPingResponseProvider.notifier).state = pingRes;
            ref.invalidate(trackingStatusProvider);
            ref.invalidate(trackingTimelineProvider);
          } catch (_) {}
        }
        return pingRes;
      }
    } catch (_) {
      // Network or API error handled silently; next ping retries automatically
    } finally {
      _isCurrentlyPinging = false;
    }
    return null;
  }

  /// Send an immediate single GPS ping
  static Future<TrackingPingResponse?> sendPing([dynamic ref, String? customAddress]) async {
    if (_isCurrentlyPinging) return null;

    final isGpsOk = await checkGpsStatus(ref);
    if (!isGpsOk) {
      return null;
    }

    final position = await LocationService.getCurrentPosition();
    if (position == null) {
      if (ref != null) {
        try {
          ref.read(isGpsEnabledProvider.notifier).state = false;
          ref.read(gpsErrorMessageProvider.notifier).state =
              'Unable to acquire GPS signal. Please check location settings.';
        } catch (_) {}
      }
      return null;
    }

    return _sendPositionPing(position, ref, customAddress);
  }

  /// Start continuous foreground + background GPS tracking.
  /// Uses a native Android Foreground Service stream (with persistent notification & WakeLock)
  /// and iOS background location updates so tracking stays active when minimized or locked.
  static Future<void> startPeriodicTracking(
    dynamic ref, {
    int intervalSeconds = 30,
  }) async {
    if (_positionSubscription != null && _trackingTimer != null && _trackingTimer!.isActive) {
      // Already running
      return;
    }

    try {
      ref.read(isLiveTrackingActiveProvider.notifier).state = true;
    } catch (_) {}

    await LocationService.ensurePermission();
    final isReady = await checkGpsStatus(ref);

    // Send immediate ping first
    if (isReady) {
      unawaited(sendPing(ref));
    }

    // 1. Start native background-capable position stream (keeps Android Foreground Service alive)
    await _positionSubscription?.cancel();
    _positionSubscription = LocationService.getBackgroundPositionStream(
      intervalSeconds: intervalSeconds,
    ).listen(
      (Position position) {
        final now = DateTime.now();
        final shouldSend = _lastPingSentAt == null ||
            now.difference(_lastPingSentAt!).inSeconds >= intervalSeconds - 2;
        if (shouldSend) {
          _sendPositionPing(position, ref);
        }
      },
      onError: (_) {
        checkGpsStatus(ref);
      },
      cancelOnError: false,
    );

    // 2. Stationary heartbeat fallback timer (fires if no movement stream event arrived)
    _trackingTimer?.cancel();
    _trackingTimer = Timer.periodic(Duration(seconds: intervalSeconds), (_) {
      final now = DateTime.now();
      final isStale = _lastPingSentAt == null ||
          now.difference(_lastPingSentAt!).inSeconds >= intervalSeconds;
      if (isStale) {
        sendPing(ref);
      }
    });
  }

  /// Stop background & periodic pinging (only when user logs out)
  static Future<void> stopPeriodicTracking([dynamic ref]) async {
    await _positionSubscription?.cancel();
    _positionSubscription = null;
    _trackingTimer?.cancel();
    _trackingTimer = null;
    if (ref != null) {
      try {
        ref.read(isLiveTrackingActiveProvider.notifier).state = false;
      } catch (_) {}
    }
  }
}
