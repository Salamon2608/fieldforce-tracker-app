import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

class LocationService {
  /// Check if device location service (GPS) is turned on
  static Future<bool> isLocationServiceEnabled() async {
    try {
      return await Geolocator.isLocationServiceEnabled();
    } catch (_) {
      return true; // web fallback
    }
  }

  /// Check whether location permissions are granted (WITHOUT triggering system popup)
  static Future<bool> hasPermission() async {
    try {
      final permission = await Geolocator.checkPermission();
      return permission == LocationPermission.always ||
          permission == LocationPermission.whileInUse;
    } catch (_) {
      return true;
    }
  }

  /// Request permission if currently denied (called during active session start)
  static Future<bool> ensurePermission() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      return permission == LocationPermission.always ||
          permission == LocationPermission.whileInUse;
    } catch (_) {
      return true;
    }
  }

  /// Explicitly request location permission (Only call on user action)
  static Future<LocationPermission> requestPermission() async {
    try {
      return await Geolocator.requestPermission();
    } catch (_) {
      return LocationPermission.denied;
    }
  }

  /// Check both GPS hardware switch and permissions
  static Future<bool> isGpsReady() async {
    final enabled = await isLocationServiceEnabled();
    if (!enabled) return false;
    final perm = await hasPermission();
    return perm;
  }

  /// Open device GPS location settings
  static Future<bool> openLocationSettings() async {
    try {
      return await Geolocator.openLocationSettings();
    } catch (_) {
      return false;
    }
  }

  /// Open app settings (if permission denied forever)
  static Future<bool> openAppSettings() async {
    try {
      return await Geolocator.openAppSettings();
    } catch (_) {
      return false;
    }
  }

  /// Stream of location service status changes (enabled / disabled)
  static Stream<ServiceStatus>? getServiceStatusStream() {
    try {
      if (kIsWeb) return null;
      return Geolocator.getServiceStatusStream();
    } catch (_) {
      return null;
    }
  }

  /// Continuous background-capable position stream.
  /// On Android, starts a native Foreground Service with a persistent notification
  /// and WakeLock so GPS tracking continues when minimized or screen-locked.
  /// On iOS, enables background location updates.
  static Stream<Position> getBackgroundPositionStream({int intervalSeconds = 30}) {
    late final LocationSettings locationSettings;

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      locationSettings = AndroidSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 0,
        intervalDuration: Duration(seconds: intervalSeconds),
        foregroundNotificationConfig: const ForegroundNotificationConfig(
          notificationTitle: 'FieldForce Live Tracking Active',
          notificationText: 'Recording field route & GPS breadcrumbs in background',
          enableWakeLock: true,
          setOngoing: true,
        ),
      );
    } else if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.macOS)) {
      locationSettings = AppleSettings(
        accuracy: LocationAccuracy.high,
        activityType: ActivityType.otherNavigation,
        distanceFilter: 0,
        pauseLocationUpdatesAutomatically: false,
        showBackgroundLocationIndicator: true,
        allowBackgroundLocationUpdates: true,
      );
    } else {
      locationSettings = const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 0,
      );
    }

    return Geolocator.getPositionStream(locationSettings: locationSettings);
  }

  /// Get current GPS location coordinates safely with timeout
  static Future<Position?> getCurrentPosition({Duration timeout = const Duration(seconds: 8)}) async {
    try {
      final enabled = await isLocationServiceEnabled();
      if (!enabled) return null;

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
          return null;
        }
      }
      if (permission == LocationPermission.deniedForever) {
        return null;
      }

      return await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: timeout,
        ),
      );
    } catch (_) {
      return null;
    }
  }
}
