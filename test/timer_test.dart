import 'package:flutter_test/flutter_test.dart';

import 'package:feed_growth_tracker/core/timer_engine.dart';

void main() {
  const engine = TimerEngine();
  final started = DateTime.utc(2026, 1, 1, 10);

  test('elapsed time is derived from timestamps', () {
    expect(
      engine.elapsed(
        started,
        started.add(const Duration(minutes: 12, seconds: 4)),
      ),
      const Duration(minutes: 12, seconds: 4),
    );
    expect(
      engine.elapsed(started, started.subtract(const Duration(seconds: 1))),
      Duration.zero,
    );
  });

  test('default target is ten minutes and extensions add two minutes', () {
    expect(engine.target(0), const Duration(minutes: 10));
    expect(engine.target(3), const Duration(minutes: 16));
  });

  test('stop before and after target remains a valid elapsed value', () {
    expect(
      engine
          .elapsed(started, started.add(const Duration(minutes: 4)))
          .inMinutes,
      4,
    );
    expect(
      engine
          .elapsed(started, started.add(const Duration(minutes: 16)))
          .inMinutes,
      16,
    );
  });
}
