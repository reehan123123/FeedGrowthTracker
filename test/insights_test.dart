import 'package:feed_growth_tracker/core/insights.dart';
import 'package:feed_growth_tracker/core/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final start = DateTime.utc(2026, 1, 1, 9);

  Measurement m(int day, double kg) => Measurement(
    id: 'm$day',
    babyId: 'b',
    measuredAt: start.add(Duration(days: day)),
    weightKg: kg,
  );

  List<FeedRecord> feeds(int fromDay, int toDay, int perDay) => [
    for (var d = fromDay; d < toDay; d++)
      for (var k = 0; k < perDay; k++)
        FeedRecord(
          id: 'f$d-$k',
          babyId: 'b',
          method: FeedingMethod.breast,
          startedAt: start.add(Duration(days: d, hours: k)),
          endedAt: start.add(Duration(days: d, hours: k, minutes: 10)),
          duration: const Duration(minutes: 10),
          target: const Duration(minutes: 10),
          extensions: 0,
          side: BreastSide.left,
        ),
  ];

  test('intervals pair weight gain with average daily feeding', () {
    final list = growthIntervals(
      [m(0, 5.0), m(10, 5.3), m(20, 5.4)],
      [...feeds(0, 10, 6), ...feeds(10, 20, 8)],
    );
    expect(list, hasLength(2));
    expect(list[0].weightGainGPerDay, closeTo(30, 0.01));
    expect(list[0].feedsPerDay, closeTo(6, 0.01));
    expect(list[1].weightGainGPerDay, closeTo(10, 0.01));
    expect(list[1].feedsPerDay, closeTo(8, 0.01));
  });

  test('feeding up while growth slows is flagged', () {
    final list = growthIntervals(
      [m(0, 5.0), m(10, 5.3), m(20, 5.4)],
      [...feeds(0, 10, 6), ...feeds(10, 20, 8)],
    );
    expect(
      compareIntervals(list[0], list[1]),
      GrowthVerdict.feedingUpGrowthDown,
    );
  });

  test('feeding down while growth rises is flagged', () {
    final list = growthIntervals(
      [m(0, 5.0), m(10, 5.1), m(20, 5.4)],
      [...feeds(0, 10, 8), ...feeds(10, 20, 6)],
    );
    expect(
      compareIntervals(list[0], list[1]),
      GrowthVerdict.growthUpFeedingDown,
    );
  });

  test('small changes are steady and same-day weights are skipped', () {
    final list = growthIntervals(
      [m(0, 5.0), m(0, 5.0), m(10, 5.3), m(20, 5.6)],
      [...feeds(0, 10, 6), ...feeds(10, 20, 6)],
    );
    expect(list, hasLength(2));
    expect(compareIntervals(list[0], list[1]), GrowthVerdict.steady);
  });

  test('daily feeds are zero-filled and hour buckets count feeds', () {
    final now = start.add(const Duration(days: 4));
    final f = feeds(3, 5, 2);
    final daily = dailyFeeds(f, days: 5, now: now);
    expect(daily, hasLength(5));
    expect(daily.fold<int>(0, (a, d) => a + d.count), 4);
    expect(feedsByHour(f).reduce((a, b) => a + b), 4);
  });
}
