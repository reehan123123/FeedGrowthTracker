# Testing

Core behavior is covered by `test/timer_test.dart` and
`test/domain_validation_test.dart`. Run:

```powershell
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
flutter build web --release
```

Supabase RLS verification requires a configured local or hosted Supabase
project. The migration is written so the SQL policies can be exercised with
two parent accounts and a separately provisioned admin account. No hosted
credentials are stored in this repository.
