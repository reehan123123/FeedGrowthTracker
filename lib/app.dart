import 'package:flutter/material.dart';

import 'app_controller.dart';
import 'theme/app_theme.dart';
import 'ui/auth_page.dart';
import 'ui/shell.dart';

export 'app_controller.dart';
export 'theme/app_theme.dart' show appTheme;
export 'ui/feeding_page.dart' show FeedingPage;

class FeedGrowthTrackerApp extends StatefulWidget {
  const FeedGrowthTrackerApp({super.key});

  @override
  State<FeedGrowthTrackerApp> createState() => _AppState();
}

class _AppState extends State<FeedGrowthTrackerApp> {
  late final AppController controller = AppController()..load();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) => MaterialApp(
      title: 'FeedGrowthTracker',
      debugShowCheckedModeBanner: false,
      // The accent theme follows the selected baby and animates between them.
      theme: appTheme(controller.activeBaby?.sex),
      themeAnimationDuration: const Duration(milliseconds: 350),
      builder: (context, child) {
        // Honour the user's font size while keeping layouts intact on phones
        // with very large accessibility text.
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(
            textScaler: media.textScaler.clamp(
              minScaleFactor: 0.9,
              maxScaleFactor: 1.3,
            ),
          ),
          child: child!,
        );
      },
      home: controller.loading
          ? const LoadingPage()
          : controller.authenticated
          ? MainShell(controller: controller)
          : AuthPage(controller: controller),
    ),
  );
}
