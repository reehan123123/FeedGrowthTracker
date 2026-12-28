import 'dart:async';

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
    return snap.docs.where((d) => d.data()['archivedAt'] == null).map((d) {
      final m = d.data();
      return Baby(
        id: d.id,
        name: m['name'] as String,
        dateOfBirth: DateTime.parse(m['dateOfBirth'] as String),
        sex: BabySex.values.byName(m['sex'] as String),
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

  /// Set when a delete times out or hits a quota; further purges are skipped
  /// for this session so the SDK's write queue is not clogged.
  static bool purgeBlocked = false;

  Future<void> _deleteAll(Query<Map<String, dynamic>> query) async {
    while (true) {
      final snap = await query.limit(100).get();
      if (snap.docs.isEmpty) return;
      final batch = db.batch();
      for (final d in snap.docs) {
        batch.delete(d.reference);
      }
      await batch.commit().timeout(const Duration(seconds: 20));
    }
  }

  /// Permanently deletes a baby and every record under it.
  Future<void> deleteBaby(String babyId) async {
    await Future.wait([
      for (final sub in _subcollections)
        _deleteAll(db.collection('babies/$babyId/$sub')),
    ]);
    await db
        .collection('babies')
        .doc(babyId)
        .delete()
        .timeout(const Duration(seconds: 20));
  }

  /// Hides babies from every screen at once. This only needs ordinary writes,
  /// so it keeps working when the database refuses deletes (for example the
  /// free plan's daily delete limit).
  Future<void> _archive(Iterable<String> ids) async {
    final list = ids.toList();
    for (var i = 0; i < list.length; i += 100) {
      final batch = db.batch();
      for (final id in list.skip(i).take(100)) {
        batch.update(db.collection('babies').doc(id), {
          'archivedAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit().timeout(const Duration(seconds: 20));
    }
  }

  /// Best-effort permanent deletion in the background. Gives up quietly on
  /// the first failure; the babies stay hidden and the next clear retries.
  Future<void> _purge(List<String> ids) async {
    if (purgeBlocked) return;
    for (final id in ids) {
      try {
        await deleteBaby(id);
      } catch (_) {
        purgeBlocked = true;
        return;
      }
    }
  }

  Future<int> _clear(Query<Map<String, dynamic>> query) async {
    final snap = await query.get();
    final visible = snap.docs
        .where((d) => d.data()['archivedAt'] == null)
        .map((d) => d.id)
        .toList();
    await _archive(visible);
    _pending = snap.docs.map((d) => d.id).toList();
    return visible.length;
  }

  List<String> _pending = [];

  /// Starts the background purge of the last cleared babies. Call it after
  /// the screens have reloaded so a stalled delete cannot delay them.
  void startPurge() {
    final ids = _pending;
    _pending = [];
    unawaited(_purge(ids));
  }

  /// Clears all babies and records owned by [uid]; the account stays.
  Future<int> deleteUserData(String uid) =>
      _clear(db.collection('babies').where('ownerId', isEqualTo: uid));

  /// Clears every baby and record. With [seedOnly], only demo-seeded babies.
  Future<int> clearBabies({bool seedOnly = false}) => _clear(
    seedOnly
        ? db.collection('babies').where('seed', isEqualTo: true)
        : db.collection('babies'),
  );

  /// Removes the account directory entry (not the Firebase Auth login).
  Future<void> deleteUserProfile(String uid) => db
      .collection('users')
      .doc(uid)
      .delete()
      .timeout(const Duration(seconds: 20));
}
