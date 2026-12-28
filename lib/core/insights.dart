import 'models.dart';

/// Feeding totals for one local calendar day.
class DayFeed {
  const DayFeed({
    required this.day,
    required this.breast,
    required this.formula,
    required this.duration,
    required this.formulaMl,
  });

  final DateTime day;
  final int breast;
  final int formula;
  final Duration duration;
  final double formulaMl;

  int get count => breast + formula;
}

/// Feeds per local day for the last [days] days (zero-filled), oldest first.
List<DayFeed> dailyFeeds(
  List<FeedRecord> feeds, {
  required int days,
  DateTime? now,
}) {
  final today = (now ?? DateTime.now()).toLocal();
  final start = DateTime(today.year, today.month, today.day - (days - 1));
  final buckets = <DateTime, List<FeedRecord>>{};
  for (final f in feeds) {
    final l = f.startedAt.toLocal();
    final d = DateTime(l.year, l.month, l.day);
    if (!d.isBefore(start)) buckets.putIfAbsent(d, () => []).add(f);
  }
  return [
    for (var i = 0; i < days; i++)
      () {
        final d = DateTime(start.year, start.month, start.day + i);
        final list = buckets[d] ?? const <FeedRecord>[];
        return DayFeed(
          day: d,
          breast: list.where((f) => f.method == FeedingMethod.breast).length,
          formula: list.where((f) => f.method == FeedingMethod.formula).length,
          duration: list.fold(Duration.zero, (a, f) => a + f.duration),
          formulaMl: list.fold(0.0, (a, f) => a + (f.amountMl ?? 0)),
        );
      }(),
  ];
}

/// Number of feeds started in each local hour of the day (0-23).
List<int> feedsByHour(List<FeedRecord> feeds) {
  final hours = List<int>.filled(24, 0);
  for (final f in feeds) {
    hours[f.startedAt.toLocal().hour]++;
  }
  return hours;
}

/// Growth and feeding between two consecutive weight measurements.
class GrowthInterval {
  const GrowthInterval({
    required this.from,
    required this.to,
    required this.days,
    required this.weightGainGPerDay,
    required this.lengthGainCmPerWeek,
    required this.feedsPerDay,
    required this.minutesPerDay,
    required this.formulaMlPerDay,
  });

  final DateTime from;
  final DateTime to;
  final int days;
  final double weightGainGPerDay;
  final double? lengthGainCmPerWeek;
  final double feedsPerDay;
  final double minutesPerDay;
  final double formulaMlPerDay;
}

/// Consecutive weight measurements (oldest first), each paired with the
/// average daily feeding between them. Same-day measurements are skipped.
List<GrowthInterval> growthIntervals(
  List<Measurement> measurements,
  List<FeedRecord> feeds,
) {
  final weighed = measurements.where((m) => m.weightKg != null).toList()
    ..sort((a, b) => a.measuredAt.compareTo(b.measuredAt));
  final result = <GrowthInterval>[];
  for (var i = 1; i < weighed.length; i++) {
    final a = weighed[i - 1];
    final b = weighed[i];
    final days = b.measuredAt.difference(a.measuredAt).inHours / 24;
    if (days < 1) continue;
    final inRange = feeds.where(
      (f) =>
          !f.startedAt.isBefore(a.measuredAt) &&
          f.startedAt.isBefore(b.measuredAt),
    );
    var minutes = 0.0;
    var ml = 0.0;
    var count = 0;
    for (final f in inRange) {
      count++;
      minutes += f.duration.inSeconds / 60;
      ml += f.amountMl ?? 0;
    }
    // No feeds recorded in the window means nothing to compare against.
    if (count == 0) continue;
    final la = a.lengthCm;
    final lb = b.lengthCm;
    result.add(
      GrowthInterval(
        from: a.measuredAt,
        to: b.measuredAt,
        days: days.round(),
        weightGainGPerDay: (b.weightKg! - a.weightKg!) * 1000 / days,
        lengthGainCmPerWeek: la == null || lb == null
            ? null
            : (lb - la) / days * 7,
        feedsPerDay: count / days,
        minutesPerDay: minutes / days,
        formulaMlPerDay: ml / days,
      ),
    );
  }
  return result;
}

enum GrowthVerdict {
  steady,
  growthSlower,
  growthFaster,
  feedingUpGrowthDown,
  growthUpFeedingDown,
  bothUp,
  bothDown,
}

double? _change(double previous, double current, double floor) {
  final base = previous.abs() < floor ? floor : previous.abs();
  return (current - previous) / base;
}

/// Percent change helpers for the UI (null when the base is too small).
double? feedingChange(GrowthInterval prev, GrowthInterval cur) =>
    prev.feedsPerDay <= 0
    ? null
    : _change(prev.feedsPerDay, cur.feedsPerDay, 0.1);

double? growthChange(GrowthInterval prev, GrowthInterval cur) =>
    _change(prev.weightGainGPerDay, cur.weightGainGPerDay, 5);

/// Compares two consecutive intervals. Changes under 5% (feeding) or 10%
/// (weight gain) are treated as steady so ordinary noise is not flagged.
GrowthVerdict compareIntervals(GrowthInterval prev, GrowthInterval cur) {
  final feed = feedingChange(prev, cur) ?? 0;
  final growth = growthChange(prev, cur) ?? 0;
  final feedUp = feed > 0.05;
  final feedDown = feed < -0.05;
  final growthUp = growth > 0.10;
  final growthDown = growth < -0.10;
  if (feedUp && growthDown) return GrowthVerdict.feedingUpGrowthDown;
  if (feedDown && growthUp) return GrowthVerdict.growthUpFeedingDown;
  if (feedUp && growthUp) return GrowthVerdict.bothUp;
  if (feedDown && growthDown) return GrowthVerdict.bothDown;
  if (growthDown) return GrowthVerdict.growthSlower;
  if (growthUp) return GrowthVerdict.growthFaster;
  return GrowthVerdict.steady;
}

String verdictTitle(GrowthVerdict v) => switch (v) {
  GrowthVerdict.steady => 'Feeding and growth are steady',
  GrowthVerdict.growthSlower => 'Weight gain slowed',
  GrowthVerdict.growthFaster => 'Weight gain picked up',
  GrowthVerdict.feedingUpGrowthDown => 'Feeding up, growth slower',
  GrowthVerdict.growthUpFeedingDown => 'Growth up, feeding lower',
  GrowthVerdict.bothUp => 'Feeding and growth both up',
  GrowthVerdict.bothDown => 'Feeding and growth both down',
};

String verdictAdvice(GrowthVerdict v) => switch (v) {
  GrowthVerdict.steady => 'Nothing stands out between the last two check-ins.',
  GrowthVerdict.growthSlower => 'Feeding stayed about the same but weight gain per day eased. Keep tracking; mention it at the next visit if it continues.',
  GrowthVerdict.growthFaster =>
    'Feeding stayed about the same while weight gain per day increased.',
  GrowthVerdict.feedingUpGrowthDown => 'Your baby fed more often but gained less per day. If this continues over a few check-ins, mention it at the next paediatric visit.',
  GrowthVerdict.growthUpFeedingDown => 'Weight gain picked up even though feeds were fewer. Larger feeds or a growth spurt can explain this.',
  GrowthVerdict.bothUp => 'More feeding lined up with faster weight gain, a typical growth-spurt pattern.',
  GrowthVerdict.bothDown => 'Both feeding and weight gain eased. Keep tracking, and check in with your paediatrician if it persists.',
};
