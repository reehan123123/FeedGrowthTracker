import 'package:cloud_firestore/cloud_firestore.dart';

import 'core/models.dart';

/// Super Admin operations against Firestore. The security rules only allow
/// these for users with an `admins/{uid}` document.
class AdminService {
  AdminService(this.db);
  final FirebaseFirestore db;

  static const _subcollections = ['feedingSessions', 'measurements'];

  DateTime? _time(Object? v) => v is Timestamp ? v.toDate() : null;

  Future<List<AppUser>> loadUsers() async {
    final snap = await db.collection('users').get();
    final users = snap.docs.map((d) {
      final m = d.data();
      return AppUser(
        uid: d.id,
        email: (m['email'] as String?) ?? d.id,
        disabled: m['disabled'] == true,
        createdAt: _time(m['createdAt']),
        lastLoginAt: _time(m['lastLoginAt']),
      );
    }).toList();
    users.sort(
      (a, b) => a.email.toLowerCase().compareTo(b.email.toLowerCase()),
    );
    return users;
  }

  Future<List<Baby>> loadBabies() async {
    final snap = await db.collection('babies').get();
    return snap.docs.map((d) {
      final m = d.data();
      return Baby(
        id: d.id,
        name: m['name'] as String,
        dateOfBirth: DateTime.parse(m['dateOfBirth'] as String),
        sex: BabySex.values.byName(m['sex'] as String),
        archived: m['archivedAt'] != null,
        ownerId: m['ownerId'] as String?,
        seed: m['seed'] == true,
      );
    }).toList();
  }

  Future<int> _count(Query<Map<String, dynamic>> q) async =>
      (await q.count().get()).count ?? 0;

  Future<int> countFeeds(String babyId) =>
      _count(db.collection('babies/$babyId/feedingSessions'));

  Future<int> countMeasurements(String babyId) =>
      _count(db.collection('babies/$babyId/measurements'));

  Future<void> setDisabled(String uid, bool disabled) =>
      db.collection('users').doc(uid).update({'disabled': disabled});

  Future<void> _deleteAll(Query<Map<String, dynamic>> query) async {
    while (true) {
      final snap = await query.limit(100).get();
      if (snap.docs.isEmpty) return;
      final batch = db.batch();
      for (final d in snap.docs) {
        batch.delete(d.reference);
      }
      await _commitWithRetry(batch);
    }
  }

  /// Firestore can answer `resource-exhausted` under bursts of writes (and on
  /// free-tier quotas); back off and retry before giving up.
  Future<void> _commitWithRetry(WriteBatch batch) async {
    var delay = const Duration(seconds: 1);
    for (var attempt = 0; ; attempt++) {
      try {
        await batch.commit();
        return;
      } on FirebaseException catch (e) {
        if (e.code != 'resource-exhausted' || attempt >= 4) rethrow;
        await Future<void>.delayed(delay);
        delay *= 2;
      }
    }
  }

  /// Deletes a baby and every record under it.
  Future<void> deleteBaby(String babyId) async {
    await Future.wait([
      for (final sub in _subcollections)
        _deleteAll(db.collection('babies/$babyId/$sub')),
    ]);
    await db.collection('babies').doc(babyId).delete();
  }

  /// Removes all babies and records owned by [uid]; the account stays.
  Future<int> deleteUserData(String uid) async {
    final snap = await db
        .collection('babies')
        .where('ownerId', isEqualTo: uid)
        .get();
    for (final d in snap.docs) {
      await deleteBaby(d.id);
    }
    return snap.docs.length;
  }

  /// Removes every baby and record. With [seedOnly], only demo-seeded babies.
  Future<int> clearBabies({bool seedOnly = false}) async {
    final q = seedOnly
        ? db.collection('babies').where('seed', isEqualTo: true)
        : db.collection('babies');
    final snap = await q.get();
    for (final d in snap.docs) {
      await deleteBaby(d.id);
    }
    return snap.docs.length;
  }

  /// Removes the account directory entry (not the Firebase Auth login).
  Future<void> deleteUserProfile(String uid) =>
      db.collection('users').doc(uid).delete();
}
