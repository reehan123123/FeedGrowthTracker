import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../app_controller.dart';
import '../core/insights.dart';
import '../core/models.dart';
import '../theme/app_theme.dart';
import 'dashboard_page.dart';
import 'format.dart';
import 'widgets.dart';

/// Growth and feeding statistics for the selected baby.
class InsightsPage extends StatefulWidget {
  const InsightsPage({
    required this.controller,
    required this.onNavigate,
    super.key,
  });
  final AppController controller;
  final ValueChanged<int> onNavigate;

  @override
  State<InsightsPage> createState() => _InsightsPageState();
}

class _InsightsPageState extends State<InsightsPage> {
  int range = 30;

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final baby = c.activeBaby;
    final textTheme = Theme.of(context).textTheme;
    final measurements = [...c.activeMeasurements]
      ..sort((a, b) => a.measuredAt.compareTo(b.measuredAt));
    final feeds = c.activeFeeds;
    final daily = dailyFeeds(feeds, days: range);
    final intervals = growthIntervals(measurements, feeds);
    final weights = measurements.where((m) => m.weightKg != null).toList();
    final lengths = measurements.where((m) => m.lengthCm != null).toList();
    final fedDays = daily.where((d) => d.count > 0).length;
    final avgFeeds = daily.isEmpty
        ? 0.0
        : daily.fold<int>(0, (a, d) => a + d.count) / daily.length;
    final rangeFeeds = daily.fold<int>(0, (a, d) => a + d.count);
    final avgLength = rangeFeeds == 0
        ? Duration.zero
        : Duration(
            seconds:
                daily.fold<int>(0, (a, d) => a + d.duration.inSeconds) ~/
                rangeFeeds,
          );

    return PageBody(
      maxWidth: 960,
      children: [
        Text('Insights', style: textTheme.headlineMedium),
        const SizedBox(height: 4),
        Text(
          baby == null
              ? 'Growth and feeding trends'
              : 'Growth and feeding trends for ${baby.name}',
          style: textTheme.bodyMedium?.copyWith(color: AppColors.muted),
        ),
        const SizedBox(height: 16),
        _SummaryTiles(
          weights: weights,
          lengths: lengths,
          avgFeeds: avgFeeds,
          avgLength: avgLength,
          range: range,
        ),
        const SizedBox(height: 20),
        _VerdictCard(
          intervals: intervals,
          onAddMeasurement: () => widget.onNavigate(Tabs.measure),
        ),
        const SizedBox(height: 20),
        const SectionTitle('Growth'),
        _ChartCard(
          title: 'Weight',
          subtitle: 'Every recorded weight, in kg',
          child: weights.length < 2
              ? _ChartEmpty(
                  message: weights.isEmpty
                      ? 'Add a measurement to start the weight curve.'
                      : 'Add one more weight to draw the curve.',
                  onTap: () => widget.onNavigate(Tabs.measure),
                )
              : _MeasureLine(
                  points: [
                    for (final m in weights) (m.measuredAt, m.weightKg!),
                  ],
                  unit: 'kg',
                  decimals: 2,
                  color: context.palette.primary,
                ),
        ),
        const SizedBox(height: 14),
        _ChartCard(
          title: 'Length',
          subtitle: 'Height or length over time, in cm',
          child: lengths.length < 2
              ? _ChartEmpty(
                  message: 'Record length at two or more check-ins to see it.',
                  onTap: () => widget.onNavigate(Tabs.measure),
                )
              : _MeasureLine(
                  points: [
                    for (final m in lengths) (m.measuredAt, m.lengthCm!),
                  ],
                  unit: 'cm',
                  decimals: 1,
                  color: context.palette.accent,
                ),
        ),
        const SizedBox(height: 14),
        _ChartCard(
          title: 'Feeding vs growth',
          subtitle: 'Both lines start at 100 at the first check-in, so you can see them move apart or together',
          height: 240,
          child: intervals.length < 2
              ? const _ChartEmpty(
                  message: 'Needs three or more weight measurements with feeds recorded in between.',
                )
              : _IndexedLines(intervals: intervals),
        ),
        const SizedBox(height: 14),
        if (intervals.isNotEmpty) ...[
          const SectionTitle('Between check-ins'),
          for (var i = intervals.length - 1; i >= 0; i--)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _IntervalRow(
                interval: intervals[i],
                previous: i > 0 ? intervals[i - 1] : null,
              ),
            ),
          const SizedBox(height: 10),
        ],
        const SectionTitle('Feeding'),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          children: [
            for (final d in const [7, 30, 90])
              _RangeChip(
                label: '$d days',
                selected: range == d,
                onTap: () => setState(() => range = d),
              ),
          ],
        ),
        const SizedBox(height: 14),
        _ChartCard(
          title: 'Feeds per day',
          subtitle: '$fedDays of $range days have feeds recorded',
          height: 220,
          legend: [
            ('Breast milk', context.palette.primary),
            ('Formula', context.palette.accent),
          ],
          child: rangeFeeds == 0
              ? _ChartEmpty(
                  message: 'No feeds in this period yet.',
                  onTap: () => widget.onNavigate(Tabs.feed),
                )
              : _FeedBars(daily: daily),
        ),
        const SizedBox(height: 14),
        _ChartCard(
          title: 'Feeding minutes per day',
          subtitle: 'Total time at the breast or bottle',
          height: 200,
          child: rangeFeeds == 0
              ? const _ChartEmpty(message: 'No feeds in this period yet.')
              : _MinutesLine(daily: daily),
        ),
        const SizedBox(height: 14),
        ResponsiveGrid(
          minTileWidth: 300,
          children: [
            _ChartCard(
              title: 'Breast vs formula',
              subtitle: 'Share of feeds in the last $range days',
              height: 190,
              child: rangeFeeds == 0
                  ? const _ChartEmpty(message: 'No feeds in this period yet.')
                  : _MethodDonut(daily: daily),
            ),
            _ChartCard(
              title: 'Busiest hours',
              subtitle: 'When feeds usually happen',
              height: 190,
              child: feeds.isEmpty
                  ? const _ChartEmpty(message: 'No feeds yet.')
                  : _HourBars(hours: feedsByHour(feeds)),
            ),
          ],
        ),
        const SizedBox(height: 18),
        const DisclaimerNote(),
      ],
    );
  }
}

class _SummaryTiles extends StatelessWidget {
  const _SummaryTiles({
    required this.weights,
    required this.lengths,
    required this.avgFeeds,
    required this.avgLength,
    required this.range,
  });

  final List<Measurement> weights;
  final List<Measurement> lengths;
  final double avgFeeds;
  final Duration avgLength;
  final int range;

  String? _delta(
    List<Measurement> list,
    double Function(Measurement) v,
    String unit,
    int dp,
  ) {
    if (list.length < 2) return null;
    final d = v(list[list.length - 1]) - v(list[list.length - 2]);
    final sign = d >= 0 ? '+' : '−';
    return '$sign${d.abs().toStringAsFixed(dp)} $unit vs last check-in';
  }

  @override
  Widget build(BuildContext context) {
    final w = weights.isEmpty ? null : weights.last.weightKg!;
    final l = lengths.isEmpty ? null : lengths.last.lengthCm!;
    return ResponsiveGrid(
      minTileWidth: 150,
      children: [
        StatTile(
          icon: Icons.monitor_weight_rounded,
          label: 'Weight',
          value: w == null ? '—' : '${w.toStringAsFixed(2)} kg',
          caption: _delta(weights, (m) => m.weightKg!, 'kg', 2),
        ),
        StatTile(
          icon: Icons.straighten_rounded,
          label: 'Length',
          value: l == null ? '—' : '${l.toStringAsFixed(1)} cm',
          caption: _delta(lengths, (m) => m.lengthCm!, 'cm', 1),
        ),
        StatTile(
          icon: Icons.local_drink_rounded,
          label: 'Feeds / day',
          value: avgFeeds.toStringAsFixed(1),
          caption: 'Average, last $range days',
          accent: true,
        ),
        StatTile(
          icon: Icons.timer_rounded,
          label: 'Avg feed',
          value: avgLength == Duration.zero ? '—' : friendlyDuration(avgLength),
          caption: 'Per feed',
        ),
      ],
    );
  }
}

class _VerdictCard extends StatelessWidget {
  const _VerdictCard({required this.intervals, required this.onAddMeasurement});
  final List<GrowthInterval> intervals;
  final VoidCallback onAddMeasurement;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
    if (intervals.length < 2) {
      return SoftCard(
        color: p.tint,
        padding: const EdgeInsets.all(18),
        onTap: onAddMeasurement,
        child: Row(
          children: [
            Icon(Icons.auto_graph_rounded, color: p.deep, size: 30),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                'Add a weight at three check-ins and we will compare feeding with growth for you.',
                style: textTheme.bodyLarge,
              ),
            ),
          ],
        ),
      );
    }
    final prev = intervals[intervals.length - 2];
    final cur = intervals.last;
    final verdict = compareIntervals(prev, cur);
    final attention =
        verdict == GrowthVerdict.feedingUpGrowthDown ||
        verdict == GrowthVerdict.bothDown;
    final tone = attention ? Colors.amber.shade800 : p.deep;
    final feedChange = feedingChange(prev, cur);
    final growth = growthChange(prev, cur);
    return SoftCard(
      color: attention ? Colors.amber.shade50 : p.tint,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                attention
                    ? Icons.insights_rounded
                    : Icons.check_circle_outline_rounded,
                color: tone,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  verdictTitle(verdict),
                  style: textTheme.titleLarge?.copyWith(color: tone),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(verdictAdvice(verdict), style: textTheme.bodyMedium),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              _DeltaPill(
                label: 'Feeds/day',
                value: '${cur.feedsPerDay.toStringAsFixed(1)}/day',
                change: feedChange,
              ),
              _DeltaPill(
                label: 'Weight gain',
                value: '${cur.weightGainGPerDay.toStringAsFixed(0)} g/day',
                change: growth,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DeltaPill extends StatelessWidget {
  const _DeltaPill({required this.label, required this.value, this.change});
  final String label;
  final String value;
  final double? change;

  @override
  Widget build(BuildContext context) {
    final pct = change;
    final up = pct != null && pct > 0.005;
    final down = pct != null && pct < -0.005;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label ',
            style: const TextStyle(color: AppColors.muted, fontSize: 13),
          ),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
          if (pct != null) ...[
            const SizedBox(width: 6),
            Icon(
              up
                  ? Icons.arrow_upward_rounded
                  : down
                  ? Icons.arrow_downward_rounded
                  : Icons.remove_rounded,
              size: 16,
              color: up
                  ? Colors.green.shade700
                  : down
                  ? AppColors.danger
                  : AppColors.muted,
            ),
            Text(
              '${(pct.abs() * 100).round()}%',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: up
                    ? Colors.green.shade700
                    : down
                    ? AppColors.danger
                    : AppColors.muted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _IntervalRow extends StatelessWidget {
  const _IntervalRow({required this.interval, this.previous});
  final GrowthInterval interval;
  final GrowthInterval? previous;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final f = DateFormat('d MMM');
    final prev = previous;
    final verdict = prev == null ? null : compareIntervals(prev, interval);
    return SoftCard(
      padding: const EdgeInsets.all(14),
      radius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${f.format(interval.from.toLocal())} → ${f.format(interval.to.toLocal())}',
                  style: textTheme.titleMedium,
                ),
              ),
              Text(
                '${interval.days} days',
                style: textTheme.bodySmall?.copyWith(color: AppColors.muted),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              _DeltaPill(
                label: 'Weight',
                value:
                    '${interval.weightGainGPerDay >= 0 ? '+' : '−'}${interval.weightGainGPerDay.abs().toStringAsFixed(0)} g/day',
                change: prev == null ? null : growthChange(prev, interval),
              ),
              _DeltaPill(
                label: 'Feeds',
                value: '${interval.feedsPerDay.toStringAsFixed(1)}/day',
                change: prev == null ? null : feedingChange(prev, interval),
              ),
              if (interval.lengthGainCmPerWeek != null)
                _DeltaPill(
                  label: 'Length',
                  value:
                      '${interval.lengthGainCmPerWeek!.toStringAsFixed(1)} cm/wk',
                ),
            ],
          ),
          if (verdict != null && verdict != GrowthVerdict.steady) ...[
            const SizedBox(height: 8),
            Text(
              verdictTitle(verdict),
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.muted,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RangeChip extends StatelessWidget {
  const _RangeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: 'Show $label',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(30),
        onTap: onTap,
        child: AnimatedContainer(
          duration: context.motion(180),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? p.primary.withValues(alpha: 0.18) : Colors.white,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: selected ? p.primary : p.soft,
              width: selected ? 1.8 : 1.2,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: selected ? p.deep : AppColors.ink,
            ),
          ),
        ),
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.title,
    required this.subtitle,
    required this.child,
    this.height = 210,
    this.legend = const [],
  });
  final String title;
  final String subtitle;
  final Widget child;
  final double height;
  final List<(String, Color)> legend;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SoftCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: textTheme.titleMedium),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: textTheme.bodySmall?.copyWith(color: AppColors.muted),
          ),
          if (legend.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 14,
              children: [
                for (final (label, color) in legend)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(label, style: textTheme.bodySmall),
                    ],
                  ),
              ],
            ),
          ],
          const SizedBox(height: 14),
          SizedBox(height: height, child: child),
        ],
      ),
    );
  }
}

class _ChartEmpty extends StatelessWidget {
  const _ChartEmpty({required this.message, this.onTap});
  final String message;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.show_chart_rounded, color: p.primary, size: 34),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: AppColors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

const _axisStyle = TextStyle(color: AppColors.muted, fontSize: 11);

FlGridData _grid(BuildContext context) => FlGridData(
  drawVerticalLine: false,
  getDrawingHorizontalLine: (_) =>
      FlLine(color: context.palette.soft, strokeWidth: 1),
);

LineTouchTooltipData _tip(
  BuildContext context,
  String Function(LineBarSpot) text,
) => LineTouchTooltipData(
  getTooltipColor: (_) => AppColors.ink,
  fitInsideHorizontally: true,
  fitInsideVertically: true,
  getTooltipItems: (spots) => [
    for (final s in spots)
      LineTooltipItem(
        text(s),
        const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
  ],
);

/// Line through every recorded value, dated on the x axis.
class _MeasureLine extends StatelessWidget {
  const _MeasureLine({
    required this.points,
    required this.unit,
    required this.decimals,
    required this.color,
  });
  final List<(DateTime, double)> points;
  final String unit;
  final int decimals;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final first = points.first.$1;
    double x(DateTime d) => d.difference(first).inHours / 24;
    final spots = [for (final (d, v) in points) FlSpot(x(d), v)];
    final values = points.map((p) => p.$2);
    final lo = values.reduce(math.min);
    final hi = values.reduce(math.max);
    final pad = math.max((hi - lo) * 0.15, hi * 0.02);
    final span = spots.last.x == 0 ? 1.0 : spots.last.x;
    final dateFmt = DateFormat('d MMM');
    return LineChart(
      LineChartData(
        minY: lo - pad,
        maxY: hi + pad,
        minX: 0,
        maxX: span,
        gridData: _grid(context),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 42,
              getTitlesWidget: (v, meta) => v == meta.min || v == meta.max
                  ? const SizedBox.shrink()
                  : Text(
                      v.toStringAsFixed(decimals == 2 ? 1 : 0),
                      style: _axisStyle,
                    ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 26,
              interval: span / 3,
              getTitlesWidget: (v, meta) => Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  dateFmt.format(
                    first.add(Duration(hours: (v * 24).round())).toLocal(),
                  ),
                  style: _axisStyle,
                ),
              ),
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: _tip(context, (s) {
            final d = first.add(Duration(hours: (s.x * 24).round())).toLocal();
            return '${DateFormat('d MMM yyyy').format(d)}\n'
                '${s.y.toStringAsFixed(decimals)} $unit';
          }),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: spots.length > 2,
            curveSmoothness: 0.25,
            preventCurveOverShooting: true,
            color: color,
            barWidth: 3.5,
            dotData: FlDotData(
              getDotPainter: (spot, percent, bar, i) => FlDotCirclePainter(
                radius: 4.5,
                color: Colors.white,
                strokeWidth: 3,
                strokeColor: color,
              ),
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  color.withValues(alpha: 0.25),
                  color.withValues(alpha: 0),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Feeding and weight gain per interval, both indexed to 100 at the start.
class _IndexedLines extends StatelessWidget {
  const _IndexedLines({required this.intervals});
  final List<GrowthInterval> intervals;

  List<FlSpot> _series(double Function(GrowthInterval) pick, double floor) {
    final base = pick(intervals.first);
    final safe = base.abs() < floor ? floor : base.abs();
    return [
      for (var i = 0; i < intervals.length; i++)
        FlSpot(i.toDouble(), pick(intervals[i]) / safe * 100),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final feed = _series((i) => i.feedsPerDay, 0.1);
    final growth = _series((i) => i.weightGainGPerDay, 5);
    final all = [...feed, ...growth].map((s) => s.y);
    final lo = all.reduce(math.min);
    final hi = all.reduce(math.max);
    final pad = math.max((hi - lo) * 0.15, 10);
    final f = DateFormat('d MMM');
    LineChartBarData bar(List<FlSpot> s, Color c) => LineChartBarData(
      spots: s,
      isCurved: s.length > 2,
      preventCurveOverShooting: true,
      color: c,
      barWidth: 3.5,
      dotData: FlDotData(
        getDotPainter: (spot, percent, b, i) => FlDotCirclePainter(
          radius: 4,
          color: Colors.white,
          strokeWidth: 3,
          strokeColor: c,
        ),
      ),
    );
    return Column(
      children: [
        Wrap(
          spacing: 16,
          children: [
            for (final (label, color) in [
              ('Feeds per day', p.primary),
              ('Weight gain per day', p.accent),
            ])
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 14,
                    height: 4,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(label, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
          ],
        ),
        const SizedBox(height: 10),
        Expanded(
          child: LineChart(
            LineChartData(
              minY: lo - pad,
              maxY: hi + pad,
              minX: 0,
              maxX: (intervals.length - 1).toDouble(),
              gridData: _grid(context),
              borderData: FlBorderData(show: false),
              extraLinesData: ExtraLinesData(
                horizontalLines: [
                  HorizontalLine(
                    y: 100,
                    color: AppColors.muted.withValues(alpha: 0.5),
                    strokeWidth: 1,
                    dashArray: [6, 4],
                  ),
                ],
              ),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(),
                rightTitles: const AxisTitles(),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 42,
                    getTitlesWidget: (v, meta) => v == meta.min || v == meta.max
                        ? const SizedBox.shrink()
                        : Text(v.toStringAsFixed(0), style: _axisStyle),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 26,
                    interval: math.max(
                      1,
                      (intervals.length / 4).ceilToDouble(),
                    ),
                    getTitlesWidget: (v, meta) {
                      final i = v.round();
                      if (i < 0 || i >= intervals.length) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          f.format(intervals[i].to.toLocal()),
                          style: _axisStyle,
                        ),
                      );
                    },
                  ),
                ),
              ),
              lineTouchData: LineTouchData(
                touchTooltipData: _tip(context, (s) {
                  final i = intervals[s.x.round()];
                  final isFeed = s.barIndex == 0;
                  return isFeed
                      ? 'Feeds: ${i.feedsPerDay.toStringAsFixed(1)}/day'
                      : 'Gain: ${i.weightGainGPerDay.toStringAsFixed(0)} g/day';
                }),
              ),
              lineBarsData: [bar(feed, p.primary), bar(growth, p.accent)],
            ),
          ),
        ),
      ],
    );
  }
}

class _FeedBars extends StatelessWidget {
  const _FeedBars({required this.daily});
  final List<DayFeed> daily;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final maxCount = daily.map((d) => d.count).reduce(math.max);
    final f = DateFormat('d MMM');
    final wide = daily.length <= 14;
    return BarChart(
      BarChartData(
        maxY: (maxCount + 1).toDouble(),
        gridData: _grid(context),
        borderData: FlBorderData(show: false),
        alignment: BarChartAlignment.spaceBetween,
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              getTitlesWidget: (v, meta) =>
                  v == meta.max || v != v.roundToDouble()
                  ? const SizedBox.shrink()
                  : Text(v.toInt().toString(), style: _axisStyle),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 26,
              interval: math.max(1, (daily.length / 5).floorToDouble()),
              getTitlesWidget: (v, meta) {
                final i = v.toInt();
                if (i < 0 || i >= daily.length) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(f.format(daily[i].day), style: _axisStyle),
                );
              },
            ),
          ),
        ),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => AppColors.ink,
            fitInsideHorizontally: true,
            fitInsideVertically: true,
            getTooltipItem: (group, gi, rod, ri) {
              final d = daily[group.x];
              return BarTooltipItem(
                '${DateFormat('EEE d MMM').format(d.day)}\n'
                '${d.breast} breast · ${d.formula} formula',
                const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              );
            },
          ),
        ),
        barGroups: [
          for (var i = 0; i < daily.length; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: daily[i].count.toDouble(),
                  width: wide ? 16 : math.max(2.5, 280 / daily.length - 1),
                  borderRadius: BorderRadius.circular(wide ? 6 : 2),
                  rodStackItems: [
                    BarChartRodStackItem(
                      0,
                      daily[i].breast.toDouble(),
                      p.primary,
                    ),
                    BarChartRodStackItem(
                      daily[i].breast.toDouble(),
                      daily[i].count.toDouble(),
                      p.accent,
                    ),
                  ],
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _MinutesLine extends StatelessWidget {
  const _MinutesLine({required this.daily});
  final List<DayFeed> daily;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final spots = [
      for (var i = 0; i < daily.length; i++)
        FlSpot(i.toDouble(), daily[i].duration.inSeconds / 60),
    ];
    final hi = spots.map((s) => s.y).reduce(math.max);
    final f = DateFormat('d MMM');
    return LineChart(
      LineChartData(
        minY: 0,
        maxY: hi + math.max(5, hi * 0.15),
        minX: 0,
        maxX: math.max(1, daily.length - 1).toDouble(),
        gridData: _grid(context),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 34,
              getTitlesWidget: (v, meta) => v == meta.max
                  ? const SizedBox.shrink()
                  : Text(v.toStringAsFixed(0), style: _axisStyle),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 26,
              interval: math.max(1, (daily.length / 5).floorToDouble()),
              getTitlesWidget: (v, meta) {
                final i = v.toInt();
                if (i < 0 || i >= daily.length) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(f.format(daily[i].day), style: _axisStyle),
                );
              },
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: _tip(context, (s) {
            final d = daily[s.x.round()];
            return '${DateFormat('EEE d MMM').format(d.day)}\n'
                '${s.y.toStringAsFixed(0)} min';
          }),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            curveSmoothness: 0.2,
            preventCurveOverShooting: true,
            color: p.deep,
            barWidth: 3,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color: p.primary.withValues(alpha: 0.15),
            ),
          ),
        ],
      ),
    );
  }
}

class _MethodDonut extends StatelessWidget {
  const _MethodDonut({required this.daily});
  final List<DayFeed> daily;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final breast = daily.fold<int>(0, (a, d) => a + d.breast);
    final formula = daily.fold<int>(0, (a, d) => a + d.formula);
    final total = breast + formula;
    final textTheme = Theme.of(context).textTheme;
    PieChartSectionData section(int v, Color c) => PieChartSectionData(
      value: v.toDouble(),
      color: c,
      radius: 26,
      showTitle: false,
    );
    return Row(
      children: [
        Expanded(
          child: PieChart(
            PieChartData(
              centerSpaceRadius: 44,
              sectionsSpace: 3,
              sections: [
                if (breast > 0) section(breast, p.primary),
                if (formula > 0) section(formula, p.accent),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _LegendLine(
              color: p.primary,
              label: 'Breast',
              value: '$breast (${(breast * 100 / total).round()}%)',
            ),
            const SizedBox(height: 10),
            _LegendLine(
              color: p.accent,
              label: 'Formula',
              value: '$formula (${(formula * 100 / total).round()}%)',
            ),
            const SizedBox(height: 10),
            Text(
              '$total feeds',
              style: textTheme.bodySmall?.copyWith(color: AppColors.muted),
            ),
          ],
        ),
      ],
    );
  }
}

class _LegendLine extends StatelessWidget {
  const _LegendLine({
    required this.color,
    required this.label,
    required this.value,
  });
  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 8),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
        ],
      ),
    ],
  );
}

class _HourBars extends StatelessWidget {
  const _HourBars({required this.hours});
  final List<int> hours;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final peak = hours.reduce(math.max);
    return BarChart(
      BarChartData(
        maxY: peak.toDouble(),
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: const AxisTitles(),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 24,
              interval: 6,
              getTitlesWidget: (v, meta) {
                final h = v.toInt();
                if (h % 6 != 0) return const SizedBox.shrink();
                final label = h == 0
                    ? '12a'
                    : h == 12
                    ? '12p'
                    : h < 12
                    ? '${h}a'
                    : '${h - 12}p';
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(label, style: _axisStyle),
                );
              },
            ),
          ),
        ),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => AppColors.ink,
            getTooltipItem: (g, gi, rod, ri) => BarTooltipItem(
              '${g.x}:00 · ${hours[g.x]} feeds',
              const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ),
        ),
        barGroups: [
          for (var h = 0; h < 24; h++)
            BarChartGroupData(
              x: h,
              barRods: [
                BarChartRodData(
                  toY: hours[h].toDouble(),
                  width: 7,
                  color: hours[h] == peak
                      ? p.deep
                      : p.primary.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(3),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
