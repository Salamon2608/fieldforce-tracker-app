import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/models/tracking_models.dart';

class RouteMapView extends StatefulWidget {
  final List<TrackingRoutePoint> routePoints;
  final List<TrackingStop> stops;
  final double height;
  final bool isInteractive;

  const RouteMapView({
    super.key,
    required this.routePoints,
    this.stops = const [],
    this.height = 260,
    this.isInteractive = true,
  });

  @override
  State<RouteMapView> createState() => _RouteMapViewState();
}

class _RouteMapViewState extends State<RouteMapView> {
  final MapController _mapController = MapController();

  LatLng _calculateCenter() {
    if (widget.routePoints.isNotEmpty) {
      final latest = widget.routePoints.last;
      return LatLng(latest.lat, latest.lng);
    }
    // Default to Puducherry HQ coordinate from Swagger
    return const LatLng(11.940218, 79.810391);
  }

  @override
  Widget build(BuildContext context) {
    final points = widget.routePoints;
    final polylineCoords = points.map((p) => LatLng(p.lat, p.lng)).toList();
    final center = _calculateCenter();

    final markers = <Marker>[];

    // 1. Start point marker (Green)
    if (points.isNotEmpty) {
      final start = points.first;
      markers.add(
        Marker(
          point: LatLng(start.lat, start.lng),
          width: 36,
          height: 36,
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.success,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: const [
                BoxShadow(color: Colors.black38, blurRadius: 4, offset: Offset(0, 2)),
              ],
            ),
            child: const Icon(LucideIcons.play, color: Colors.white, size: 16),
          ),
        ),
      );
    }

    // 2. Stops markers (Amber)
    for (final stop in widget.stops) {
      markers.add(
        Marker(
          point: LatLng(stop.lat, stop.lng),
          width: 32,
          height: 32,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.amber,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: const [
                BoxShadow(color: Colors.black38, blurRadius: 4, offset: Offset(0, 2)),
              ],
            ),
            child: const Icon(LucideIcons.pause, color: Colors.black87, size: 14),
          ),
        ),
      );
    }

    // 3. Current / Latest location marker (Cyan / Pulsing)
    if (points.length > 1) {
      final latest = points.last;
      markers.add(
        Marker(
          point: LatLng(latest.lat, latest.lng),
          width: 40,
          height: 40,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.3),
                  shape: BoxShape.circle,
                ),
              ),
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: const [
                    BoxShadow(color: Colors.black38, blurRadius: 6, offset: Offset(0, 2)),
                  ],
                ),
                child: const Icon(LucideIcons.navigation, color: Colors.white, size: 14),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      height: widget.height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: center,
              initialZoom: 15.0,
              interactionOptions: InteractionOptions(
                flags: widget.isInteractive ? InteractiveFlag.all : InteractiveFlag.none,
              ),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'in.goldeneye.employee',
              ),
              if (polylineCoords.length >= 2)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: polylineCoords,
                      color: AppColors.primary,
                      strokeWidth: 4.5,
                      borderStrokeWidth: 1.5,
                      borderColor: Colors.white.withValues(alpha: 0.6),
                    ),
                  ],
                ),
              MarkerLayer(markers: markers),
            ],
          ),

          // Map Header Overlay: Route summary pill
          Positioned(
            top: 12,
            left: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.75),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.success,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${points.length} waypoints recorded',
                    style: const TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),

          // Recenter Button
          Positioned(
            bottom: 12,
            right: 12,
            child: FloatingActionButton.small(
              heroTag: 'recenter_map_${widget.hashCode}',
              backgroundColor: AppColors.surface,
              foregroundColor: AppColors.primary,
              onPressed: () {
                _mapController.move(center, 15.0);
              },
              child: const Icon(LucideIcons.crosshair, size: 18),
            ),
          ),
        ],
      ),
    );
  }
}
