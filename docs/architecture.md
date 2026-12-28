# Architecture

The Flutter web client is organized around a small application controller and
typed domain models. `lib/core` contains validation, timer calculation and the
feed alarm; `lib/app.dart` contains the responsive presentation shell and
`lib/ui` the screens. Firebase is initialised from the public web options in
`lib/firebase_options.dart`; no admin credential ever reaches the browser.

Production reads and writes go through Firebase Authentication and Cloud
Firestore, protected by `firestore.rules`. Demo mode uses local preferences and
is explicitly labeled; it is not an authorization boundary and is not for
production data.

Parent screens expose only babies owned by the signed-in user. Admin navigation
is shown when an `admins/{uid}` document exists for the user; UI hiding is
convenience only and the Firestore rules are the security boundary.
