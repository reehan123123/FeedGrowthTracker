# FeedGrowthTracker

FeedGrowthTracker is a calm, mobile-first Flutter Web app for tracking baby
feeding sessions and measurements. It uses Supabase Auth/PostgreSQL with RLS
in production and is designed for Cloudflare Pages.

## Run

```powershell
flutter pub get
flutter run -d chrome `
  --dart-define=SUPABASE_URL=https://your-project.supabase.co `
  --dart-define=SUPABASE_PUBLISHABLE_KEY=sb_publishable_replace_me
```

Without those defines the app opens in a clearly labeled local demo mode. Demo
data is stored only in the browser and must not be used for real records.

## Alarm sound

When a running feed reaches its target, a bundled alarm loops until you tap
Silence, +2 min or Stop. The sound is "Alarm Clock (Directory.Audio)" by
Yoo-toob-FX, CC0 1.0 (see `assets/audio/ALARM-LICENSE.txt`). It is packaged in
the app and not fetched at runtime. Browsers require a tap before playing audio,
so Start feed unlocks it.

## Quality gates

```powershell
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
flutter build web --release
```

See `docs/architecture.md`, `docs/database.md`,
`docs/deployment-cloudflare-pages.md`, and `docs/testing.md`.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
