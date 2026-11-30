import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/models/tracking_models.dart';
import '../widgets/route_map_view.dart';

class FullScreenMapScreen extends StatelessWidget {
  final TrackingTimeline timeline;

  const FullScreenMapScreen({super.key, required this.timeline});

  @override
  Widget build(BuildContext context) {
    final points = timeline.routePoints;
    final latest = points.isNotEmpty ? points.last : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Live Field Route Map'),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.x, size: 20),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      body: Stack(
        children: [
          // 1. Full Screen Interactive Map
          RouteMapView(
            routePoints: timeline.routePoints,
            stops: timeline.stops,
            height: MediaQuery.of(context).size.height,
            isInteractive: true,
          ),

          // 2. Floating Live Metrics Card at Bottom
          if (latest != null)
            Positioned(
              bottom: 24,
              left: 16,
              right: 16,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.accent,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'Latest Recorded Location',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        Text(
                          latest.timeFormatted.isNotEmpty ? latest.timeFormatted : latest.recordedAt,
                          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                    if (latest.address != null && latest.address!.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        latest.address!,
                        style: const TextStyle(fontSize: 12, color: AppColors.textPrimary),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const Divider(height: 18, color: AppColors.border),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildStat('Distance', '${timeline.totalDistanceKm.toStringAsFixed(1)} km'),
                        _buildStat('Speed', '${latest.speedKmh.toStringAsFixed(0)} km/h'),
                        _buildStat('Battery', '${latest.battery}%'),
                        _buildStat('Stops', '${timeline.stops.length}'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.primary)),
      ],
    );
  }
}
