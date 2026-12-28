import 'dart:math';

import 'models.dart';

/// Synthetic data for local previews only. It is generated in memory when the
/// app is built with `--dart-define=SEED_DEMO=true` and never reaches Firebase.
class DemoSeed {
  DemoSeed._(this.babies, this.feeds, this.measurements);

  final List<Baby> babies;
  final List<FeedRecord> feeds;
  final List<Measurement> measurements;

  /// Fake parent accounts that own the seeded babies (two babies each).
  List<AppUser> get users => [
    for (var i = 0; i < 3; i++)
      AppUser(
        uid: 'seed-user-$i',
        email:
            '${const ['asha.parent', 'rohan.parent', 'sana.parent'][i]}@example.com',
        createdAt: DateTime.now().subtract(Duration(days: 300 - i * 20)),
        lastLoginAt: DateTime.now().subtract(Duration(hours: 2 + i * 9)),
      ),
  ];
  static const _profiles = [
    ('Aanya', BabySex.girl, 9, 0.15),
    ('Vivaan', BabySex.boy, 10, 0.30),
    ('Meera', BabySex.girl, 8, 0.05),
    ('Arjun', BabySex.boy, 9, 0.45),
    ('Kiara', BabySex.unspecified, 10, 0.20),
    ('Ishaan', BabySex.boy, 8, 0.10),
  ];

  factory DemoSeed.generate([DateTime? clock]) {
    final now = (clock ?? DateTime.now()).toUtc();
    final rng = Random(42);
    final babies = <Baby>[];
    final feeds = <FeedRecord>[];
    final measurements = <Measurement>[];

    for (var i = 0; i < _profiles.length; i++) {
      final (name, sex, months, formulaShare) = _profiles[i];
      final birth = DateTime.utc(now.year, now.month - months, now.day);
      final id = 'seed-baby-$i';
      babies.add(
        Baby(
          id: id,
          name: name,
          dateOfBirth: birth,
          sex: sex,
          ownerId: 'seed-user-${i % 3}',
          seed: true,
        ),
      );

      final days = now.difference(birth).inDays;
      var n = 0;
      for (var d = days; d >= 0; d--) {
        final day = DateTime.utc(now.year, now.month, now.day - d);
        final ageMonths = (days - d) / 30.4;
        final perDay = d < 45 ? 6 : (ageMonths < 2 ? 8 : 3);
        for (var k = 0; k < perDay; k++) {
          final hour = (24 / perDay) * k + rng.nextDouble() * 1.5;
          final started = day.add(Duration(minutes: (hour * 60).round()));
          if (started.isAfter(now.subtract(const Duration(minutes: 20)))) {
            continue;
          }
          final formula = rng.nextDouble() < formulaShare;
          final seconds = formula
              ? 300 + rng.nextInt(420)
              : 480 + rng.nextInt(540);
          final extensions = seconds > 600 ? ((seconds - 600) / 120).ceil() : 0;
          feeds.add(
            FeedRecord(
              id: 'seed-feed-$i-${n++}',
              babyId: id,
              method: formula ? FeedingMethod.formula : FeedingMethod.breast,
              startedAt: started,
              endedAt: started.add(Duration(seconds: seconds)),
              duration: Duration(seconds: seconds),
              target: Duration(seconds: 600 + 120 * extensions),
              extensions: extensions,
              side: formula
                  ? null
                  : BreastSide.values[rng.nextInt(BreastSide.values.length)],
              amountMl: formula
                  ? (90 + ageMonths * 8 + rng.nextInt(30)).roundToDouble()
                  : null,
            ),
          );
        }
      }

      final girlAdj = sex == BabySex.girl ? -0.25 : 0.0;
      var m = 0;
      for (var d = days; d >= 0; d -= 14) {
        final age = (days - d) / 30.4;
        measurements.add(
          Measurement(
            id: 'seed-m-$i-${m++}',
            babyId: id,
            measuredAt: DateTime.utc(now.year, now.month, now.day - d, 9),
            weightKg: double.parse(
              (3.3 +
                      girlAdj +
                      0.9 * age -
                      0.03 * age * age +
                      rng.nextDouble() * 0.15)
                  .toStringAsFixed(2),
            ),
            lengthCm: double.parse(
              (50 + 2.6 * age - 0.08 * age * age + rng.nextDouble() * 0.6)
                  .toStringAsFixed(1),
            ),
          ),
        );
      }
    }
    feeds.sort((a, b) => b.startedAt.compareTo(a.startedAt));
    measurements.sort((a, b) => b.measuredAt.compareTo(a.measuredAt));
    return DemoSeed._(babies, feeds, measurements);
  }
}
