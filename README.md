# FeedGrowthTracker

FeedGrowthTracker is a calm, mobile-first Flutter Web app for tracking baby
feeding sessions and measurements. Production uses Firebase Authentication,
Cloud Firestore (with security rules) and Firebase Hosting.

**Live:** https://feedgrowth-tracker-2026.web.app

## Run

```powershell
flutter pub get
flutter run -d chrome --web-port 5173
```

The Firebase web config in `lib/firebase_options.dart` is public by design; access
is enforced by `firestore.rules`. If Firebase cannot initialise, the app falls
back to a clearly labeled local demo mode whose data stays in the browser.

## Deploy

```powershell
flutter build web --release
firebase deploy --project feedgrowth-tracker-2026
```

See `docs/deployment-firebase.md`.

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

See `docs/architecture.md`, `docs/database.md`, `docs/deployment-firebase.md`
and `docs/testing.md`.
