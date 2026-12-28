# Database (Cloud Firestore)

Rules live in `firestore.rules`; deploy with `firebase deploy --only firestore`.

| Path | Fields | Access |
| --- | --- | --- |
| `admins/{uid}` | marker document | Read own only; never client-writable. Create it in the Firebase console or Admin SDK to make a Super Admin. |
| `babies/{babyId}` | `ownerId`, `name`, `dateOfBirth` (yyyy-MM-dd), `sex` (`girl`/`boy`/`unspecified`), `archivedAt`, `createdAt` | Owner read/create/update; Super Admin read. No deletes. |
| `babies/{babyId}/feedingSessions/{id}` | `createdBy`, `method`, `startedAt`, `endedAt`, `durationSeconds`, `targetSeconds`, `extensionSeconds`, `breastSide`, `formulaAmountMl`, `notes`, `createdAt` | Baby owner read/create; Super Admin read. Document id is client-generated, so retries are idempotent. |
| `babies/{babyId}/measurements/{id}` | `createdBy`, `measuredAt`, `weightKg`, `lengthCm`, `notes`, `createdAt` | Same as feeding sessions. |

Rules validate ownership, enum values, timestamps, positive numbers, and the
breast-side / formula-amount rule per method. Everything else is denied.
The default database is in the region chosen when it was created.

## Super Admin tools

- `users/{uid}` (email, createdAt, lastLoginAt, disabled) is written by each client at sign-in. Only a Super Admin can change `disabled`; restricted users are denied by the rules and signed out by the app.
- Admins can delete babies and their records (clear demo data, clear a user's data, clear all). Removing a user deletes their data and directory entry; the Firebase login itself can only be deleted in the console.
- `dart run tool/seed_firestore.dart <ownerUid>` writes the synthetic demo data with `seed: true` (needs `FIREBASE_ACCESS_TOKEN`). `--dart-define=SEED_DEMO=true` shows the same data locally without touching Firebase.

## Clearing data

Admin clears first archive babies (rchivedAt), which hides them everywhere using ordinary writes, then purge them in the background. If Firestore refuses deletes (free-plan delete quota), the data stays hidden and is purged by a later clear.

