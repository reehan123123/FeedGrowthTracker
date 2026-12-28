import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../theme/app_theme.dart';
import 'feed_timeline.dart';
import 'measurements_page.dart';
import 'widgets.dart';

/// Read-only operational view. Only reachable when the server-provided role
/// flag marks the user as a Super Admin; RLS remains the real boundary.
class AdminPage extends StatelessWidget {
  const AdminPage({required this.controller, super.key});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final measurements = controller.activeMeasurements
      ..sort((a, b) => b.measuredAt.compareTo(a.measuredAt));
    return PageBody(
      maxWidth: 960,
      children: [
        Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: p.soft,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(Icons.shield_rounded, color: p.deep),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Super Admin insights', style: textTheme.headlineSmall),
                  Text(
                    'Read-only operational view',
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SoftCard(
          padding: const EdgeInsets.all(16),
          color: p.tint,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline_rounded, color: p.deep, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Growth trends need clinical context; this app is not diagnostic.',
                  style: textTheme.bodyMedium,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        ResponsiveGrid(
          minTileWidth: 200,
          children: [
            StatTile(
              icon: Icons.child_care_rounded,
              label: 'Babies',
              value: '${controller.babies.length}',
            ),
            StatTile(
              icon: Icons.local_drink_rounded,
              label: 'Feeds loaded',
              value: '${controller.feeds.length}',
              accent: true,
            ),
            StatTile(
              icon: Icons.monitor_weight_rounded,
              label: 'Measurements',
              value: '${controller.measurements.length}',
            ),
          ],
        ),
        const SizedBox(height: 24),
        const SectionTitle('Selected baby timeline'),
        if (controller.activeFeeds.isEmpty && measurements.isEmpty)
          const EmptyState(
            icon: Icons.insights_rounded,
            title: 'No records to show',
            message:
                'Feeds and measurements for the selected baby appear here.',
          )
        else ...[
          FeedTimeline(feeds: controller.activeFeeds, groupByDay: true),
          for (final m in measurements)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: MeasurementCard(measurement: m),
            ),
        ],
      ],
    );
  }
}
