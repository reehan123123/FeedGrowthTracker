# Testing

Core behavior is covered by `test/timer_test.dart`,
`test/domain_validation_test.dart` and `test/widget_test.dart`. Run:

```powershell
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
flutter build web --release
```

Firestore rules were exercised against the live project with REST calls using a
throwaway account: an owner can create and read their own baby, while creating a
baby for another owner and writing `admins/*` are both denied. Re-run that
check after changing `firestore.rules`. No credentials are stored in this
repository.
