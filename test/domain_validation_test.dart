import 'package:flutter_test/flutter_test.dart';

import 'package:feed_growth_tracker/core/models.dart';
import 'package:feed_growth_tracker/core/validation.dart';

void main() {
  test('breast feeds require a side and formula feeds require quantity', () {
    expect(validateFeed(FeedingMethod.breast, null, null), isNotNull);
    expect(validateFeed(FeedingMethod.breast, BreastSide.both, null), isNull);
    expect(validateFeed(FeedingMethod.formula, null, ''), isNotNull);
    expect(validateFeed(FeedingMethod.formula, null, '120'), isNull);
  });

  test('positive measurements and conversions are validated', () {
    expect(validatePositiveNumber('0', 'Weight'), isNotNull);
    expect(validatePositiveNumber('3.4', 'Weight'), isNull);
    expect(ouncesToMl(1), closeTo(29.5735, 0.001));
    expect(poundsToKg(1), closeTo(0.45359, 0.0001));
    expect(inchesToCm(1), closeTo(2.54, 0.0001));
  });
}
