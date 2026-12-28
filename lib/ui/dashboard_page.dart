import 'dart:async';

import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../core/models.dart';
import '../core/timer_engine.dart';
import '../theme/app_theme.dart';
import 'baby_dialog.dart';
import 'feed_timeline.dart';
import 'format.dart';
import 'widgets.dart';

/// Destination indices shared with the shell.
class Tabs {
  static const today = 0;
  static const feed = 1;
  static const history = 2;
  static const measure = 3;
  static const insights = 4;
  static const admin = 5;
}

class DashboardPage extends StatelessWidget {
  const DashboardPage({
    required this.controller,
    required this.onNavigate,
    super.key,
  });
  final AppController controller;
  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) {
    final baby = controller.activeBaby;
    if (baby == null) return const SizedBox.shrink();
    final feeds = controller.activeFeeds
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    final now = DateTime.now();
    final today = feeds
        .where((f) => DateUtils.isSameDay(f.startedAt.toLocal(), now))
        .toList();
    final total = today.fold(Duration.zero, (a, f) => a + f.duration);
    final breast = today.where((f) => f.method == FeedingMethod.breast).length;
    final last = feeds.firstOrNull;

    final stats = ResponsiveGrid(
      minTileWidth: 210,
      children: [
        StatTile(
          icon: Icons.restaurant_rounded,
          label: 'Feeds today',
          value: '${today.length}',
          caption: today.isEmpty
              ? 'None yet'
              : '$breast breast · ${today.length - breast} formula',
        ),
        StatTile(
          icon: Icons.timer_rounded,
          label: 'Total feeding time',
          value: today.isEmpty ? '0m' : friendlyDuration(total),
          caption: 'Across today',
          accent: true,
        ),
        StatTile(
          icon: Icons.schedule_rounded,
          label: 'Last feed',
          value: last == null ? '—' : timeAgo(last.startedAt),
          caption: last == null
              ? 'No feeds yet'
              : 'at ${clockTime(last.startedAt)}',
        ),
      ],
    );

    final actions = ResponsiveGrid(
      minTileWidth: 260,
      children: [
        _ActionCard(
          icon: Icons.play_circle_fill_rounded,
          title: 'Start a feed',
          subtitle: 'Breast or formula, with a gentle timer',
          filled: true,
          onTap: () => onNavigate(Tabs.feed),
        ),
        _ActionCard(
          icon: Icons.straighten_rounded,
          title: 'Add measurement',
          subtitle: 'Record weight and length',
          onTap: () => onNavigate(Tabs.measure),
        ),
      ],
    );

    final recent = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          'Recent feeds',
          trailing: feeds.isEmpty
              ? null
              : TextButton(
                  onPressed: () => onNavigate(Tabs.history),
                  child: const Text('View all'),
                ),
        ),
        if (feeds.isEmpty)
          EmptyState(
            icon: Icons.local_drink_rounded,
            title: 'Your first feed will live here',
            message: 'Start a feed and it will appear on this timeline, ready to look back on.',
            actionLabel: 'Start a feed',
            onAction: () => onNavigate(Tabs.feed),
          )
        else
          FeedTimeline(feeds: feeds.take(5).toList()),
      ],
    );

    return PageBody(
      children: [
        _Hero(baby: baby, controller: controller),
        if (controller.hasActiveFeed) ...[
          const SizedBox(height: 16),
          _LiveFeedBanner(
            controller: controller,
            onResume: () => onNavigate(Tabs.feed),
          ),
        ],
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (context, constraints) {
            final left = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SectionTitle('Today at a glance'),
                stats,
                const SizedBox(height: 20),
                const SectionTitle('Quick actions'),
                actions,
              ],
            );
            if (constraints.maxWidth >= 980) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 6, child: left),
                  const SizedBox(width: 28),
                  Expanded(flex: 5, child: recent),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [left, const SizedBox(height: 20), recent],
            );
          },
        ),
        const DisclaimerNote(),
      ],
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.baby, required this.controller});
  final Baby baby;
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
    return SoftCard(
      padding: EdgeInsets.zero,
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [p.soft, p.accentSoft],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -30,
            top: -40,
            child: _Circle(150, Colors.white.withValues(alpha: 0.35)),
          ),
          Positioned(
            right: 70,
            bottom: -50,
            child: _Circle(100, Colors.white.withValues(alpha: 0.25)),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              children: [
                BabyAvatar(baby: baby, size: 76),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        greeting(),
                        style: textTheme.bodyMedium?.copyWith(
                          color: p.deep,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        baby.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          _Chip(Icons.cake_rounded, ageText(baby.dateOfBirth)),
                          _Chip(Icons.palette_rounded, p.name),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: 'Add another baby',
                  onPressed: () => showBabyDialog(context, controller),
                  icon: const Icon(Icons.person_add_alt_1_rounded),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Circle extends StatelessWidget {
  const _Circle(this.size, this.color);
  final double size;
  final Color color;
  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    ),
  );
}

class _Chip extends StatelessWidget {
  const _Chip(this.icon, this.text);
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.75),
      borderRadius: BorderRadius.circular(30),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: context.palette.deep),
        const SizedBox(width: 6),
        Text(
          text,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: context.palette.deep,
          ),
        ),
      ],
    ),
  );
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.filled = false,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fg = filled ? Colors.white : AppColors.ink;
    return SoftCard(
      onTap: onTap,
      semanticLabel: title,
      padding: const EdgeInsets.all(20),
      gradient: filled
          ? LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [p.primary, p.deep],
            )
          : null,
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: filled
                  ? Colors.white.withValues(alpha: 0.22)
                  : p.accentSoft,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(
              icon,
              size: 30,
              color: filled ? Colors.white : p.accent,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(color: fg),
                ),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: filled
                        ? Colors.white.withValues(alpha: 0.9)
                        : AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.arrow_forward_rounded, color: fg),
        ],
      ),
    );
  }
}

class _LiveFeedBanner extends StatefulWidget {
  const _LiveFeedBanner({required this.controller, required this.onResume});
  final AppController controller;
  final VoidCallback onResume;

  @override
  State<_LiveFeedBanner> createState() => _LiveFeedBannerState();
}

class _LiveFeedBannerState extends State<_LiveFeedBanner> {
  Timer? ticker;

  @override
  void initState() {
    super.initState();
    ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final started = c.activeStartedAt;
    if (started == null) return const SizedBox.shrink();
    final p = context.palette;
    return SoftCard(
      onTap: widget.onResume,
      padding: const EdgeInsets.all(16),
      semanticLabel: 'Feed in progress. Tap to resume.',
      child: Row(
        children: [
          Icon(Icons.favorite_rounded, color: p.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Feed in progress · ${formatDuration(c.timer.elapsed(started, DateTime.now()))}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          Text(
            'Resume',
            style: TextStyle(color: p.deep, fontWeight: FontWeight.w800),
          ),
          Icon(Icons.chevron_right_rounded, color: p.deep),
        ],
      ),
    );
  }
}
