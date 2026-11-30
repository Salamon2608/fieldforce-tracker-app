import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/location_service.dart';
import '../../data/models/tracking_models.dart';
import '../controllers/tracking_controller.dart';
import '../widgets/route_map_view.dart';
import 'full_screen_map_screen.dart';

class LiveTrackingScreen extends ConsumerStatefulWidget {
  const LiveTrackingScreen({super.key});

  @override
  ConsumerState<LiveTrackingScreen> createState() => _LiveTrackingScreenState();
}

class _LiveTrackingScreenState extends ConsumerState<LiveTrackingScreen> with WidgetsBindingObserver {
  bool _isPinging = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      LiveTrackingService.startPeriodicTracking(ref);
      LiveTrackingService.checkGpsStatus(ref);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      LiveTrackingService.checkGpsStatus(ref);
      LiveTrackingService.sendPing(ref);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // Keep live tracking active across entire application session
    super.dispose();
  }

  void _showMandatoryTrackingDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(LucideIcons.shieldAlert, color: AppColors.warning, size: 22),
            SizedBox(width: 10),
            Text('Mandatory Policy', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ],
        ),
        content: const Text(
          'Real-time GPS tracking is mandatory while on field duty per company policy. Employees do not have permission to disable live tracking.',
          style: TextStyle(fontSize: 14, color: AppColors.textSecondary, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Understood', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildGpsWarningCard(String? errorMsg) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(LucideIcons.alertTriangle, color: AppColors.error, size: 20),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'GPS LOCATION TURNED OFF',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.error,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            errorMsg ??
                'Live tracking requires device GPS to be enabled. Please turn on device location to continue recording breadcrumbs.',
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.3),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.error,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () async {
                    await LocationService.openLocationSettings();
                    await LiveTrackingService.checkGpsStatus(ref);
                  },
                  icon: const Icon(LucideIcons.locateFixed, size: 16),
                  label: const Text('Turn On GPS Location', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _changeDate(int deltaDays) {
    final currentStr = ref.read(trackingTimelineDateProvider);
    final dt = DateTime.tryParse(currentStr) ?? DateTime.now();
    final newDt = dt.add(Duration(days: deltaDays));
    final y = newDt.year.toString().padLeft(4, '0');
    final m = newDt.month.toString().padLeft(2, '0');
    final d = newDt.day.toString().padLeft(2, '0');
    ref.read(trackingTimelineDateProvider.notifier).state = '$y-$m-$d';
  }

  Future<void> _handleManualPing() async {
    setState(() => _isPinging = true);
    final res = await LiveTrackingService.sendPing(ref);
    if (mounted) {
      setState(() => _isPinging = false);
      if (res != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('GPS Ping recorded at ${res.recordedAt}!'),
            backgroundColor: AppColors.success,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to record location. Ensure GPS is enabled.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isTrackingActive = ref.watch(isLiveTrackingActiveProvider);
    final isGpsEnabled = ref.watch(isGpsEnabledProvider);
    final gpsErrorMsg = ref.watch(gpsErrorMessageProvider);
    final statusAsync = ref.watch(trackingStatusProvider);
    final timelineAsync = ref.watch(trackingTimelineProvider);
    final selectedDateStr = ref.watch(trackingTimelineDateProvider);

    final parsedDate = DateTime.tryParse(selectedDateStr) ?? DateTime.now();
    final formattedDate = DateFormat('EEEE, dd MMM yyyy').format(parsedDate);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Live GPS & Breadcrumbs'),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.refreshCw, size: 20),
            tooltip: 'Refresh Timeline',
            onPressed: () {
              ref.invalidate(trackingStatusProvider);
              ref.invalidate(trackingTimelineProvider);
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(trackingStatusProvider);
          ref.invalidate(trackingTimelineProvider);
        },
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          children: [
            // 0. High-Priority GPS Disabled Alert (Shown if GPS turned off)
            if (!isGpsEnabled)
              _buildGpsWarningCard(gpsErrorMsg),

            // 1. Live Tracking Control Banner (Default Enabled & Locked)
            _buildLiveStatusCard(isTrackingActive, isGpsEnabled, statusAsync.value),
            const SizedBox(height: 16),

            // 2. Today's Field Statistics
            _buildMetricsGrid(statusAsync.value?.todayStats, timelineAsync.value),
            const SizedBox(height: 20),

            // 3. Date Selector for Route Timeline
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(LucideIcons.chevronLeft, size: 20),
                    onPressed: () => _changeDate(-1),
                  ),
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: parsedDate,
                        firstDate: DateTime(2025),
                        lastDate: DateTime(2030),
                      );
                      if (picked != null) {
                        final y = picked.year.toString().padLeft(4, '0');
                        final m = picked.month.toString().padLeft(2, '0');
                        final d = picked.day.toString().padLeft(2, '0');
                        ref.read(trackingTimelineDateProvider.notifier).state = '$y-$m-$d';
                      }
                    },
                    child: Row(
                      children: [
                        const Icon(LucideIcons.calendarDays, size: 16, color: AppColors.primary),
                        const SizedBox(width: 8),
                        Text(
                          formattedDate,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(LucideIcons.chevronRight, size: 20),
                    onPressed: () => _changeDate(1),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 4. Interactive Live Route Map & Breadcrumbs
            timelineAsync.when(
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (err, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('Failed to load route: $err'),
                ),
              ),
              data: (TrackingTimeline? timeline) {
                final points = timeline?.routePoints ?? [];
                if (points.isEmpty) {
                  return Container(
                    padding: const EdgeInsets.all(32),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Center(
                      child: Column(
                        children: [
                          Icon(LucideIcons.mapPinOff, size: 40, color: AppColors.textMuted),
                          SizedBox(height: 12),
                          Text(
                            'No GPS breadcrumbs recorded for this day',
                            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Map Section Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Live Route Map',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        if (timeline != null)
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            ),
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => FullScreenMapScreen(timeline: timeline),
                                ),
                              );
                            },
                            icon: const Icon(LucideIcons.maximize2, size: 14, color: AppColors.primary),
                            label: const Text(
                              'Full Screen',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Embedded Interactive OpenStreetMap with Polylines & Markers
                    RouteMapView(
                      routePoints: points,
                      stops: timeline?.stops ?? [],
                      height: 250,
                      isInteractive: true,
                    ),
                    const SizedBox(height: 20),

                    // Waypoints List Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Route Breadcrumbs & Waypoints',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          '${points.length} points',
                          style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Waypoints List
                    for (int i = 0; i < points.length; i++)
                      _buildTimelineWaypointCard(points[i], i + 1, i == points.length - 1),
                  ],
                );
              },
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildLiveStatusCard(bool isTrackingActive, bool isGpsEnabled, TrackingMyStatus? status) {
    final statusColor = !isGpsEnabled
        ? AppColors.error
        : (isTrackingActive ? AppColors.accent : AppColors.textMuted);
    final statusText = !isGpsEnabled
        ? 'GPS DISABLED — ACTION REQUIRED'
        : (isTrackingActive ? 'LIVE TRACKING ACTIVE (MANDATORY)' : 'TRACKING PAUSED');

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: !isGpsEnabled ? AppColors.error.withValues(alpha: 0.5) : AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: statusColor,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    statusText,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                      color: statusColor,
                    ),
                  ),
                ],
              ),
              InkWell(
                onTap: _showMandatoryTrackingDialog,
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.accent.withValues(alpha: 0.3)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(LucideIcons.lock, size: 12, color: AppColors.accent),
                      SizedBox(width: 4),
                      Text(
                        'ALWAYS ON',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: AppColors.accent,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            !isGpsEnabled
                ? 'Your device GPS is currently switched off. Please turn on GPS location so the app can track breadcrumbs.'
                : 'Device is automatically streaming real-time breadcrumbs to central fleet dashboard as per company policy.',
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: !isGpsEnabled ? AppColors.error : AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _isPinging
                      ? null
                      : () async {
                          if (!isGpsEnabled) {
                            await LocationService.openLocationSettings();
                            await LiveTrackingService.checkGpsStatus(ref);
                          } else {
                            await _handleManualPing();
                          }
                        },
                  icon: _isPinging
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : Icon(!isGpsEnabled ? LucideIcons.locateFixed : LucideIcons.navigation, size: 16),
                  label: Text(
                    _isPinging
                        ? 'Pinging GPS...'
                        : (!isGpsEnabled ? 'Enable GPS in Settings' : 'Ping Location Now'),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricsGrid(TrackingTodayStats? todayStats, TrackingTimeline? timeline) {
    final dist = todayStats?.totalDistanceKm ?? timeline?.totalDistanceKm ?? 0;
    final maxSpeed = todayStats?.maxSpeedKmh ?? timeline?.maxSpeedKmh ?? 0;
    final travelTime = timeline?.totalTravelTime ?? '${todayStats?.travelTimeMins ?? 0}m';
    final points = timeline?.totalPoints ?? todayStats?.pointsCount ?? 0;

    return Row(
      children: [
        Expanded(
          child: _buildMetricTile(
            'Distance',
            '${dist.toStringAsFixed(1)} km',
            AppColors.primary,
            LucideIcons.milestone,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildMetricTile(
            'Max Speed',
            '${maxSpeed.toStringAsFixed(0)} km/h',
            Colors.amber,
            LucideIcons.gauge,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildMetricTile(
            'Travel Time',
            travelTime,
            AppColors.accent,
            LucideIcons.hourglass,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildMetricTile(
            'Points',
            '$points',
            Colors.cyan,
            LucideIcons.mapPin,
          ),
        ),
      ],
    );
  }

  Widget _buildMetricTile(String title, String value, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
              Icon(icon, size: 12, color: color),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: color),
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineWaypointCard(TrackingRoutePoint point, int index, bool isLast) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '#$index Waypoint',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    point.timeFormatted.isNotEmpty ? point.timeFormatted : point.recordedAt,
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: (point.speedKmh > 0 ? AppColors.accent : Colors.amber).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  point.speedKmh > 0 ? '${point.speedKmh} km/h' : 'Stationary',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: point.speedKmh > 0 ? AppColors.accent : Colors.amber,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (point.address != null && point.address!.isNotEmpty)
            Row(
              children: [
                const Icon(LucideIcons.mapPin, size: 14, color: AppColors.textMuted),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    point.address!,
                    style: const TextStyle(fontSize: 12, color: AppColors.textPrimary),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                'Lat: ${point.lat.toStringAsFixed(6)}, Lng: ${point.lng.toStringAsFixed(6)}',
                style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
              ),
              const Spacer(),
              const Icon(LucideIcons.battery, size: 12, color: AppColors.textMuted),
              const SizedBox(width: 4),
              Text(
                '${point.battery}%',
                style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
