# Deployment (Firebase Hosting)

- Project: `feedgrowth-tracker-2026`
- Site: https://feedgrowth-tracker-2026.web.app (also `.firebaseapp.com`)
- Config: `firebase.json` (hosting from `build/web`, SPA rewrite to
  `/index.html`, Firestore rules/indexes, Email/Password sign-in),
  `.firebaserc`.

## Manual deploy

```powershell
npm install -g firebase-tools
firebase login
flutter build web --release
firebase deploy --project feedgrowth-tracker-2026
```

Use `--only hosting`, `--only firestore` or `--only auth` to deploy one part.

## CI deploy

`.github/workflows/ci-and-deploy.yml` verifies every push and deploys `main`.
It needs one GitHub secret, `FIREBASE_SERVICE_ACCOUNT` (a service account JSON
with Firebase Hosting Admin and Firebase Rules Admin roles). Never commit it.

## Custom domain

Add a domain you own under Hosting > Add custom domain in the Firebase console
and create the DNS records it shows.

## Super Admin

Create a document at `admins/{uid}` (any content) in the console for the user.
