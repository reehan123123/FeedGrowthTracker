import 'package:flutter/material.dart';

import '../core/models.dart';
import '../core/timer_engine.dart';
import '../theme/app_theme.dart';
import 'format.dart';
import 'widgets.dart';

Color feedColor(BuildContext context, FeedingMethod method) =>
    method == FeedingMethod.breast
    ? context.palette.primary
    : context.palette.accent;

Color feedSoftColor(BuildContext context, FeedingMethod method) =>
    method == FeedingMethod.breast
    ? context.palette.soft
    : context.palette.accentSoft;

IconData feedIcon(FeedingMethod method) => method == FeedingMethod.breast
    ? Icons.favorite_rounded
    : Icons.water_drop_rounded;

String feedDetail(FeedRecord f) {
  if (f.method == FeedingMethod.breast) {
    final side = f.side;
    if (side == null) return 'Breast milk';
    return switch (side) {
      BreastSide.left => 'Left side',
      BreastSide.right => 'Right side',
      BreastSide.both => 'Both sides',
    };
  }
  final ml = f.amountMl;
  return ml == null
      ? 'Formula'
      : '${ml.toStringAsFixed(ml % 1 == 0 ? 0 : 1)} ml';
}

/// Vertical timeline of feeds. With [groupByDay] a dated header with a daily
/// summary precedes each day. Days render lazily in pages so long histories
/// stay fast.
class FeedTimeline extends StatefulWidget {
  const FeedTimeline({
    required this.feeds,
    this.groupByDay = false,
    this.pageDays = 7,
    super.key,
  });
  final List<FeedRecord> feeds;
  final bool groupByDay;
  final int pageDays;

  @override
  State<FeedTimeline> createState() => _FeedTimelineState();
}

class _FeedTimelineState extends State<FeedTimeline> {
  int shownDays = 0;

  @override
  Widget build(BuildContext context) {
    final feeds = widget.feeds;
    final groupByDay = widget.groupByDay;
    final sorted = [...feeds]
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    if (!groupByDay) return _Group(feeds: sorted);
    final groups = <DateTime, List<FeedRecord>>{};
    for (final f in sorted) {
      final l = f.startedAt.toLocal();
      groups.putIfAbsent(DateTime(l.year, l.month, l.day), () => []).add(f);
    }
    final limit = shownDays == 0 ? widget.pageDays : shownDays;
    final entries = groups.entries.toList();
    final visible = entries.take(limit);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final entry in visible) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 10),
            child: Row(
              children: [
                Text(
                  dayLabel(entry.key),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(width: 10),
                Text(
                  '${entry.value.length} ${entry.value.length == 1 ? 'feed' : 'feeds'} · '
                  '${friendlyDuration(entry.value.fold(Duration.zero, (a, f) => a + f.duration))}',
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: AppColors.muted),
                ),
              ],
            ),
          ),
          _Group(feeds: entry.value),
          const SizedBox(height: 6),
        ],
        if (entries.length > limit)
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 8),
            child: GradientButton(
              icon: Icons.expand_more_rounded,
              label: 'Show earlier days (${entries.length - limit} more)',
              height: 52,
              tonal: true,
              onPressed: () => setState(() => shownDays = limit + 14),
            ),
          ),
      ],
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.feeds});
  final List<FeedRecord> feeds;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var i = 0; i < feeds.length; i++)
        _TimelineRow(
          feed: feeds[i],
          isFirst: i == 0,
          isLast: i == feeds.length - 1,
        ),
    ],
  );
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.feed,
    required this.isFirst,
    required this.isLast,
  });
  final FeedRecord feed;
  final bool isFirst;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = feedColor(context, feed.method);
    final soft = feedSoftColor(context, feed.method);
    final line = p.soft;
    final textTheme = Theme.of(context).textTheme;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 64,
            child: Padding(
              padding: const EdgeInsets.only(top: 20),
              child: Text(
                clockTime(feed.startedAt),
                textAlign: TextAlign.right,
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.muted,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          SizedBox(
            width: 34,
            child: Column(
              children: [
                Container(
                  width: 2,
                  height: 22,
                  color: isFirst ? Colors.transparent : line,
                ),
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                    boxShadow: [
                      BoxShadow(
                        color: color.withValues(alpha: 0.4),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Container(
                    width: 2,
                    color: isLast ? Colors.transparent : line,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SoftCard(
                padding: const EdgeInsets.all(14),
                radius: 20,
                semanticLabel:
                    '${methodLabel(feed.method)}, ${feedDetail(feed)}, '
                    '${friendlyDuration(feed.duration)} at ${clockTime(feed.startedAt)}',
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: soft,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        feedIcon(feed.method),
                        color: color,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            methodLabel(feed.method),
                            style: textTheme.titleMedium,
                          ),
                          Text(
                            feedDetail(feed),
                            style: textTheme.bodyMedium?.copyWith(
                              color: AppColors.muted,
                            ),
                          ),
                          if (feed.notes != null)
                            Text(
                              feed.notes!,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodySmall?.copyWith(
                                fontStyle: FontStyle.italic,
                                color: AppColors.muted,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: soft,
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Text(
                        formatDuration(feed.duration),
                        style: TextStyle(
                          color: p.deep,
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
