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
