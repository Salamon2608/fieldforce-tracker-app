class TrackingTodayStats {
  final String date;
  final num totalDistanceKm;
  final num maxSpeedKmh;
  final int stopsCount;
  final int pointsCount;
  final int travelTimeMins;
  final int haltTimeMins;

  const TrackingTodayStats({
    required this.date,
    this.totalDistanceKm = 0,
    this.maxSpeedKmh = 0,
    this.stopsCount = 0,
    this.pointsCount = 0,
    this.travelTimeMins = 0,
    this.haltTimeMins = 0,
  });

  factory TrackingTodayStats.fromJson(Map<String, dynamic> json) {
    return TrackingTodayStats(
      date: json['date']?.toString() ?? '',
      totalDistanceKm: (json['total_distance_km'] as num?) ?? 0,
      maxSpeedKmh: (json['max_speed_kmh'] as num?) ?? 0,
      stopsCount: json['stops_count'] is int
          ? json['stops_count']
          : int.tryParse(json['stops_count']?.toString() ?? '0') ?? 0,
      pointsCount: json['points_count'] is int
          ? json['points_count']
          : int.tryParse(json['points_count']?.toString() ?? '0') ?? 0,
      travelTimeMins: json['travel_time_mins'] is int
          ? json['travel_time_mins']
          : int.tryParse(json['travel_time_mins']?.toString() ?? '0') ?? 0,
      haltTimeMins: json['halt_time_mins'] is int
          ? json['halt_time_mins']
          : int.tryParse(json['halt_time_mins']?.toString() ?? '0') ?? 0,
    );
  }
}

class TrackingMyStatus {
  final int employeeId;
  final String employeeNo;
  final String name;
  final bool isFieldEmployee;
  final bool isLiveTrackingEnabled;
  final double? lastKnownLat;
  final double? lastKnownLng;
  final String? lastKnownAddress;
  final String? lastLocationUpdatedAt;
  final int? currentBatteryLevel;
  final bool isMoving;
  final int recommendedIntervalSecs;
  final TrackingTodayStats todayStats;

  const TrackingMyStatus({
    required this.employeeId,
    required this.employeeNo,
    required this.name,
    this.isFieldEmployee = false,
    this.isLiveTrackingEnabled = false,
    this.lastKnownLat,
    this.lastKnownLng,
    this.lastKnownAddress,
    this.lastLocationUpdatedAt,
    this.currentBatteryLevel,
    this.isMoving = false,
    this.recommendedIntervalSecs = 30,
    this.todayStats = const TrackingTodayStats(date: ''),
  });

  factory TrackingMyStatus.fromJson(Map<String, dynamic> json) {
    final statsMap = json['today_stats'] as Map<String, dynamic>? ?? {};

    return TrackingMyStatus(
      employeeId: json['employee_id'] is int
          ? json['employee_id']
          : int.tryParse(json['employee_id']?.toString() ?? '0') ?? 0,
      employeeNo: json['employee_no']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Employee',
      isFieldEmployee: json['is_field_employee'] == true,
      isLiveTrackingEnabled: json['is_live_tracking_enabled'] == true,
      lastKnownLat: (json['last_known_lat'] as num?)?.toDouble(),
      lastKnownLng: (json['last_known_lng'] as num?)?.toDouble(),
      lastKnownAddress: json['last_known_address']?.toString(),
      lastLocationUpdatedAt: json['last_location_updated_at']?.toString(),
      currentBatteryLevel: json['current_battery_level'] is int
          ? json['current_battery_level']
          : int.tryParse(json['current_battery_level']?.toString() ?? ''),
      isMoving: json['is_moving'] == true,
      recommendedIntervalSecs: json['recommended_interval_secs'] is int
          ? json['recommended_interval_secs']
          : int.tryParse(json['recommended_interval_secs']?.toString() ?? '30') ?? 30,
      todayStats: TrackingTodayStats.fromJson(statsMap),
    );
  }
}

class TrackingPingResponse {
  final int? pingId;
  final String recordedAt;
  final int batteryPercentage;
  final bool isMoving;
  final String? lastKnownAddress;
  final int nextPingIntervalSeconds;

  const TrackingPingResponse({
    this.pingId,
    required this.recordedAt,
    this.batteryPercentage = 100,
    this.isMoving = false,
    this.lastKnownAddress,
    this.nextPingIntervalSeconds = 30,
  });

  factory TrackingPingResponse.fromJson(Map<String, dynamic> json) {
    return TrackingPingResponse(
      pingId: json['ping_id'] is int ? json['ping_id'] : int.tryParse(json['ping_id']?.toString() ?? ''),
      recordedAt: json['recorded_at']?.toString() ?? '',
      batteryPercentage: json['battery_percentage'] is int
          ? json['battery_percentage']
          : int.tryParse(json['battery_percentage']?.toString() ?? '100') ?? 100,
      isMoving: json['is_moving'] == true,
      lastKnownAddress: json['last_known_address']?.toString(),
      nextPingIntervalSeconds: json['next_ping_interval_seconds'] is int
          ? json['next_ping_interval_seconds']
          : int.tryParse(json['next_ping_interval_seconds']?.toString() ?? '30') ?? 30,
    );
  }
}

class TrackingRoutePoint {
  final int id;
  final double lat;
  final double lng;
  final String recordedAt;
  final String timeFormatted;
  final num speedKmh;
  final num accuracy;
  final int battery;
  final bool isCharging;
  final String activity;
  final String? address;

  const TrackingRoutePoint({
    required this.id,
    required this.lat,
    required this.lng,
    required this.recordedAt,
    required this.timeFormatted,
    this.speedKmh = 0,
    this.accuracy = 0,
    this.battery = 100,
    this.isCharging = false,
    this.activity = 'still',
    this.address,
  });

  factory TrackingRoutePoint.fromJson(Map<String, dynamic> json) {
    return TrackingRoutePoint(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      lat: (json['lat'] as num?)?.toDouble() ?? 0.0,
      lng: (json['lng'] as num?)?.toDouble() ?? 0.0,
      recordedAt: json['recorded_at']?.toString() ?? '',
      timeFormatted: json['time_formatted']?.toString() ?? '',
      speedKmh: (json['speed_kmh'] as num?) ?? (json['speed'] as num?) ?? 0,
      accuracy: (json['accuracy'] as num?) ?? 0,
      battery: json['battery'] is int
          ? json['battery']
          : int.tryParse(json['battery']?.toString() ?? '100') ?? 100,
      isCharging: json['is_charging'] == true,
      activity: json['activity']?.toString() ?? json['activity_type']?.toString() ?? 'still',
      address: json['address']?.toString(),
    );
  }
}

class TrackingStop {
  final int id;
  final double lat;
  final double lng;
  final String? arrivedAt;
  final String? departedAt;
  final int durationMinutes;
  final String durationFormatted;
  final String? address;

  const TrackingStop({
    required this.id,
    required this.lat,
    required this.lng,
    this.arrivedAt,
    this.departedAt,
    this.durationMinutes = 0,
    this.durationFormatted = '0m',
    this.address,
  });

  factory TrackingStop.fromJson(Map<String, dynamic> json) {
    return TrackingStop(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      lat: (json['lat'] as num?)?.toDouble() ?? 0.0,
      lng: (json['lng'] as num?)?.toDouble() ?? 0.0,
      arrivedAt: json['arrived_at']?.toString(),
      departedAt: json['departed_at']?.toString(),
      durationMinutes: json['duration_minutes'] is int
          ? json['duration_minutes']
          : int.tryParse(json['duration_minutes']?.toString() ?? '0') ?? 0,
      durationFormatted: json['duration_formatted']?.toString() ?? '0m',
      address: json['address']?.toString(),
    );
  }
}

class TrackingTimeline {
  final String date;
  final int totalPoints;
  final num totalDistanceKm;
  final String totalTravelTime;
  final int totalTravelTimeMinutes;
  final String totalHaltTime;
  final int totalHaltTimeMinutes;
  final num maxSpeedKmh;
  final num avgSpeedKmh;
  final String state;
  final bool isOnline;
  final String lastSeen;
  final String? encodedPolyline;
  final List<TrackingRoutePoint> routePoints;
  final List<TrackingStop> stops;

  const TrackingTimeline({
    required this.date,
    this.totalPoints = 0,
    this.totalDistanceKm = 0,
    this.totalTravelTime = '0m',
    this.totalTravelTimeMinutes = 0,
    this.totalHaltTime = '0m',
    this.totalHaltTimeMinutes = 0,
    this.maxSpeedKmh = 0,
    this.avgSpeedKmh = 0,
    this.state = 'offline',
    this.isOnline = false,
    this.lastSeen = 'Unknown',
    this.encodedPolyline,
    this.routePoints = const [],
    this.stops = const [],
  });

  factory TrackingTimeline.fromJson(Map<String, dynamic> json) {
    final status = json['current_status'] as Map<String, dynamic>? ?? {};
    final rawPoints = json['route_points'] as List<dynamic>? ?? [];
    final rawStops = json['stops'] as List<dynamic>? ?? [];

    return TrackingTimeline(
      date: json['date']?.toString() ?? '',
      totalPoints: json['total_points'] is int
          ? json['total_points']
          : int.tryParse(json['total_points']?.toString() ?? '0') ?? 0,
      totalDistanceKm: (json['total_distance_km'] as num?) ?? 0,
      totalTravelTime: json['total_travel_time']?.toString() ?? '0m',
      totalTravelTimeMinutes: json['total_travel_time_minutes'] is int
          ? json['total_travel_time_minutes']
          : int.tryParse(json['total_travel_time_minutes']?.toString() ?? '0') ?? 0,
      totalHaltTime: json['total_halt_time']?.toString() ?? '0m',
      totalHaltTimeMinutes: json['total_halt_time_minutes'] is int
          ? json['total_halt_time_minutes']
          : int.tryParse(json['total_halt_time_minutes']?.toString() ?? '0') ?? 0,
      maxSpeedKmh: (json['max_speed_kmh'] as num?) ?? 0,
      avgSpeedKmh: (json['avg_speed_kmh'] as num?) ?? 0,
      state: status['state']?.toString() ?? 'offline',
      isOnline: status['is_online'] == true,
      lastSeen: status['last_seen']?.toString() ?? 'Just now',
      encodedPolyline: json['encoded_polyline']?.toString(),
      routePoints: rawPoints.map((e) => TrackingRoutePoint.fromJson(e as Map<String, dynamic>)).toList(),
      stops: rawStops.map((e) => TrackingStop.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }
}
