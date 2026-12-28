import 'package:feed_growth_tracker/app.dart';
import 'package:feed_growth_tracker/core/feed_alarm.dart';
import 'package:feed_growth_tracker/core/models.dart';
import 'package:feed_growth_tracker/ui/shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

AppController controllerWithBaby({BabySex sex = BabySex.unspecified}) =>
    AppController()
      ..loading = false
      ..demoMode = true
      ..babies = [
        Baby(
          id: 'test-baby',
          name: 'Test Baby',
          dateOfBirth: DateTime(2026, 1, 1),
          sex: sex,
        ),
      ]
      ..activeBabyId = 'test-baby';

Widget host(Widget child, {BabySex? sex}) => MaterialApp(
  theme: appTheme(sex),
  home: Scaffold(body: child),
);

void main() {
  testWidgets('feeding page opens with breast milk and side controls', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controller = controllerWithBaby();
    await tester.pumpWidget(host(FeedingPage(controller: controller)));

    expect(controller.activeMethod, FeedingMethod.breast);
    expect(find.text('Breast milk'), findsOneWidget);
    expect(find.text('Which side?'), findsOneWidget);
    expect(find.text('Left'), findsOneWidget);
    expect(find.text('Both'), findsOneWidget);
    expect(find.text('Start feed'), findsOneWidget);
  });

  testWidgets('choosing formula hides side controls and shows quantity', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controller = controllerWithBaby();
    await tester.pumpWidget(host(FeedingPage(controller: controller)));

    await tester.tap(find.text('Formula milk'));
    await tester.pumpAndSettle();

    expect(find.text('Which side?'), findsNothing);
    expect(find.text('Amount consumed'), findsOneWidget);
  });

  test('alarm rings once when the 10 minute target is reached', () {
    final controller = controllerWithBaby();
    final alarm = FeedAlarm();
    final started = DateTime.utc(2026, 1, 1, 10);
    controller.activeStartedAt = started;

    alarm.check(controller, started.add(const Duration(minutes: 9)));
    expect(alarm.ringing, isFalse);

    alarm.check(controller, started.add(const Duration(minutes: 10)));
    expect(alarm.ringing, isTrue);

    alarm.silence();
    alarm.check(controller, started.add(const Duration(minutes: 11)));
    expect(alarm.ringing, isFalse, reason: 'silenced alarm must not repeat');

    controller.activeExtensions = 1;
    alarm.check(controller, started.add(const Duration(minutes: 11)));
    expect(alarm.ringing, isFalse);
    alarm.check(controller, started.add(const Duration(minutes: 12)));
    expect(alarm.ringing, isTrue, reason: 'rings again at the extended target');
  });

  testWidgets('parents never see the admin destination', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controller = controllerWithBaby();
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(BabySex.girl),
        home: MainShell(controller: controller),
      ),
    );
    expect(find.text('Admin'), findsNothing);

    controller.isAdmin = true;
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(BabySex.girl),
        home: MainShell(controller: controller),
      ),
    );
    await tester.pump();
    expect(find.text('Admin'), findsOneWidget);
  });
}
