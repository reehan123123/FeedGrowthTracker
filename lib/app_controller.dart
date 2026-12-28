import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'admin_service.dart';
import 'core/demo_seed.dart';
import 'core/feed_alarm.dart';
import 'core/models.dart';
import 'core/timer_engine.dart';
import 'firebase_options.dart';

class AppController extends ChangeNotifier {
  AppController();
  FirebaseAuth? auth;
  FirebaseFirestore? db;
  final TimerEngine timer = const TimerEngine();
  final FeedAlarm alarm = FeedAlarm();
  SharedPreferences? prefs;
  bool loading = true;
  bool demoMode = false;
  User? user;
  bool isAdmin = false;
  List<Baby> babies = [];
  List<FeedRecord> feeds = [];
  List<Measurement> measurements = [];
  String? activeBabyId;
  DateTime? activeStartedAt;
  FeedingMethod activeMethod = FeedingMethod.breast;
  BreastSide? activeSide = BreastSide.left;
  int activeExtensions = 0;

  // Super Admin data (loaded only for admins).
  List<AppUser> adminUsers = [];
  List<Baby> adminBabies = [];
  Map<String, int> adminFeedCounts = {};
  Map<String, int> adminMeasurementCounts = {};
  bool adminBusy = false;
  String? authNotice;
  DateTime? _adminLoadedAt;

  AdminService? get _admin => db == null ? null : AdminService(db!);
  bool get authenticated => user != null || demoMode;
  Baby? get activeBaby => babies.where((b) => b.id == activeBabyId).firstOrNull;
  List<FeedRecord> get activeFeeds =>
      feeds.where((f) => f.babyId == activeBabyId).toList();
  List<Measurement> get activeMeasurements =>
      measurements.where((m) => m.babyId == activeBabyId).toList();
  bool get hasActiveFeed => activeStartedAt != null;

  @override
  void dispose() {
    alarm.dispose();
    super.dispose();
  }

  Future<void> load() async {
    prefs = await SharedPreferences.getInstance();
    if (const bool.fromEnvironment('SEED_DEMO')) {
      // Local preview only: synthetic in-memory data, Firebase never contacted.
      final seed = DemoSeed.generate();
      demoMode = true;
      isAdmin = true;
      babies = seed.babies;
      feeds = seed.feeds;
      measurements = seed.measurements;
      activeBabyId = babies.first.id;
      adminUsers = seed.users;
      _demoAdminCounts();
      loading = false;
      notifyListeners();
      return;
    }
    try {
      await Firebase.initializeApp(options: firebaseWebOptions);
      auth = FirebaseAuth.instance;
      db = FirebaseFirestore.instance;
      // authStateChanges emits the restored session first, so it also
      // finishes the initial load.
      auth!.authStateChanges().listen((u) async {
        user = u;
        if (u == null) {
          isAdmin = false;
        } else {
          // Show the loading skeleton while the profile and data sync,
          // instead of leaving the sign-in form idle.
          if (!loading) {
            loading = true;
            notifyListeners();
          }
          try {
            if (await _syncProfile(u)) await _loadRemote();
          } catch (_) {
            // Keep the signed-in shell usable if a read fails transiently.
          }
        }
        loading = false;
        notifyListeners();
      });
      return;
    } catch (_) {
      // The UI remains usable in local mode when Firebase cannot initialise.
    }
    loading = false;
    notifyListeners();
  }

  Future<void> enterDemo() async {
    demoMode = true;
    final raw = prefs?.getString('demo_data');
    if (raw != null) {
      _loadDemo(raw);
      // Earlier builds pre-created a sample profile; drop it if untouched.
      final seeded = babies.where((b) => b.id == 'demo-baby').firstOrNull;
      if (seeded != null &&
          !feeds.any((f) => f.babyId == seeded.id) &&
          !measurements.any((m) => m.babyId == seeded.id)) {
        babies = babies.where((b) => b.id != seeded.id).toList();
        activeBabyId = babies.firstOrNull?.id;
        await _saveDemo();
      }
    }
    await restoreActive();
    notifyListeners();
  }

  Future<void> signIn(String email, String password) =>
      auth!.signInWithEmailAndPassword(email: email, password: password);
  Future<void> signUp(String email, String password) =>
      auth!.createUserWithEmailAndPassword(email: email, password: password);
  Future<void> sendPasswordReset(String email) =>
      auth!.sendPasswordResetEmail(email: email);
  Future<void> signOut() async {
    if (demoMode) {
      demoMode = false;
      user = null;
    } else {
      babies = [];
      feeds = [];
      measurements = [];
      activeBabyId = null;
      await auth!.signOut();
    }
    notifyListeners();
  }

  DocumentReference<Map<String, dynamic>> _babyRef(String id) =>
      db!.collection('babies').doc(id);

  /// Records the account in the user directory. Returns false (and signs the
  /// user out) when a Super Admin has restricted the account.
  Future<bool> _syncProfile(User u) async {
    final ref = db!.collection('users').doc(u.uid);
    final snap = await ref.get();
    if (!snap.exists) {
      await ref.set({
        'email': u.email ?? '',
        'createdAt': FieldValue.serverTimestamp(),
        'lastLoginAt': FieldValue.serverTimestamp(),
        'disabled': false,
      });
      return true;
    }
    if (snap.data()?['disabled'] == true) {
      authNotice =
          'This account has been restricted. Please contact the administrator.';
      babies = [];
      feeds = [];
      measurements = [];
      activeBabyId = null;
      isAdmin = false;
      await auth!.signOut();
      return false;
    }
    authNotice = null;
    await ref.update({
      'email': u.email ?? '',
      'lastLoginAt': FieldValue.serverTimestamp(),
    });
    return true;
  }

  Future<void> loadAdmin({bool force = true}) async {
    if (!isAdmin) return;
    final last = _adminLoadedAt;
    if (!force &&
        last != null &&
        DateTime.now().difference(last) < const Duration(minutes: 1)) {
      return;
    }
    if (demoMode) {
      _demoAdminCounts();
      notifyListeners();
      return;
    }
    final service = _admin;
    if (service == null) return;
    adminBusy = true;
    notifyListeners();
    try {
      adminUsers = await service.loadUsers();
      adminBabies = await service.loadBabies();
      final feedCounts = <String, int>{};
      final measurementCounts = <String, int>{};
      await Future.wait(
        adminBabies.map((b) async {
          feedCounts[b.id] = await service.countFeeds(b.id);
          measurementCounts[b.id] = await service.countMeasurements(b.id);
        }),
      );
      adminFeedCounts = feedCounts;
      adminMeasurementCounts = measurementCounts;
      _adminLoadedAt = DateTime.now();
    } finally {
      adminBusy = false;
      notifyListeners();
    }
  }

  void _demoAdminCounts() {
    adminBabies = babies;
    adminFeedCounts = {
      for (final b in babies) b.id: feeds.where((f) => f.babyId == b.id).length,
    };
    adminMeasurementCounts = {
      for (final b in babies)
        b.id: measurements.where((m) => m.babyId == b.id).length,
    };
  }

  Future<void> setUserRestricted(AppUser target, bool restricted) async {
    if (demoMode) {
      adminUsers = [
        for (final u in adminUsers)
          if (u.uid == target.uid)
            AppUser(
              uid: u.uid,
              email: u.email,
              disabled: restricted,
              createdAt: u.createdAt,
              lastLoginAt: u.lastLoginAt,
            )
          else
            u,
      ];
      notifyListeners();
      return;
    }
    await _admin!.setDisabled(target.uid, restricted);
    await loadAdmin();
  }

  Future<int> deleteUserData(AppUser target) async {
    if (demoMode) {
      final ids = adminBabies
          .where((b) => b.ownerId == target.uid)
          .map((b) => b.id)
          .toSet();
      _removeBabies(ids);
      return ids.length;
    }
    final n = await _admin!.deleteUserData(target.uid);
    await _reloadAfterAdminChange();
    return n;
  }

  /// Removes the directory entry and all data for [target]. The Firebase
  /// login itself can only be removed from the Firebase console.
  Future<void> removeUser(AppUser target) async {
    await deleteUserData(target);
    if (demoMode) {
      adminUsers = adminUsers.where((u) => u.uid != target.uid).toList();
      notifyListeners();
      return;
    }
    await _admin!.deleteUserProfile(target.uid);
    await loadAdmin();
  }

  Future<int> clearAllData({bool seedOnly = false}) async {
    if (demoMode) {
      final ids = (seedOnly ? adminBabies.where((b) => b.seed) : adminBabies)
          .map((b) => b.id)
          .toSet();
      _removeBabies(ids);
      return ids.length;
    }
    final n = await _admin!.clearBabies(seedOnly: seedOnly);
    await _reloadAfterAdminChange();
    return n;
  }

  void _removeBabies(Set<String> ids) {
    babies = babies.where((b) => !ids.contains(b.id)).toList();
    feeds = feeds.where((f) => !ids.contains(f.babyId)).toList();
    measurements = measurements.where((m) => !ids.contains(m.babyId)).toList();
    if (!babies.any((b) => b.id == activeBabyId)) {
      activeBabyId = babies.firstOrNull?.id;
    }
    _demoAdminCounts();
    notifyListeners();
  }

  Future<void> _reloadAfterAdminChange() async {
    try {
      await _loadRemote().timeout(const Duration(seconds: 15));
      await loadAdmin().timeout(const Duration(seconds: 20));
    } catch (_) {
      // The archive already hid the data; a slow refresh must not trap the UI.
    }
    _admin?.startPurge();
  }

  Future<void> _loadRemote() async {
    if (user == null || db == null) return;
    final snap = await db!
        .collection('babies')
        .where('ownerId', isEqualTo: user!.uid)
        .get();
    babies = snap.docs
        .map((d) => _babyFromMap(d.id, d.data()))
        .where((b) => !b.archived)
        .toList();
    if (!babies.any((b) => b.id == activeBabyId)) {
      activeBabyId = babies.firstOrNull?.id;
    }
    if (activeBabyId != null) {
      final feedSnap = await _babyRef(activeBabyId!)
          .collection('feedingSessions')
          .orderBy('startedAt', descending: true)
          .get();
      feeds = feedSnap.docs.map((d) => _feedFromMap(d.id, d.data())).toList();
      final measurementSnap = await _babyRef(activeBabyId!)
          .collection('measurements')
          .orderBy('measuredAt', descending: true)
          .get();
      measurements = measurementSnap.docs
          .map((d) => _measurementFromMap(d.id, d.data()))
          .toList();
    } else {
      feeds = [];
      measurements = [];
    }
    final admin = await db!.collection('admins').doc(user!.uid).get();
    isAdmin = admin.exists;
    notifyListeners();
  }

  Future<void> addBaby({
    required String name,
    required DateTime dateOfBirth,
    required BabySex sex,
  }) async {
    final baby = Baby(
      id: _id(),
      name: name.trim(),
      dateOfBirth: dateOfBirth,
      sex: sex,
    );
    babies = [...babies, baby];
    activeBabyId = baby.id;
    if (demoMode) {
      await _saveDemo();
    } else {
      await _babyRef(baby.id).set({
        'ownerId': user!.uid,
        'name': baby.name,
        'dateOfBirth': DateFormat('yyyy-MM-dd').format(dateOfBirth),
        'sex': sex.name,
        'archivedAt': null,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    notifyListeners();
  }

  void selectBaby(String id) {
    activeBabyId = id;
    activeMethod = FeedingMethod.breast;
    activeSide = BreastSide.left;
    activeExtensions = 0;
    _loadRemote();
    notifyListeners();
  }

  void startFeed() {
    if (hasActiveFeed) return;
    activeStartedAt = DateTime.now().toUtc();
    _persistActive();
    notifyListeners();
  }

  void extendFeed() {
    if (!hasActiveFeed) return;
    activeExtensions++;
    _persistActive();
    notifyListeners();
  }

  Future<void> stopFeed({required double? amountMl, String? notes}) async {
    final started = activeStartedAt;
    final babyId = activeBabyId;
    if (started == null || babyId == null) return;
    final ended = DateTime.now().toUtc();
    final record = FeedRecord(
      id: _id(),
      babyId: babyId,
      method: activeMethod,
      startedAt: started,
      endedAt: ended,
      duration: timer.elapsed(started, ended),
      target: timer.target(activeExtensions),
      extensions: activeExtensions,
      side: activeMethod == FeedingMethod.breast ? activeSide : null,
      amountMl: amountMl,
      notes: notes,
    );
    if (demoMode) {
      feeds = [record, ...feeds];
      await _saveDemo();
    } else {
      // The record id is the document id, so a retried save cannot duplicate.
      await _babyRef(babyId).collection('feedingSessions').doc(record.id).set({
        'createdBy': user!.uid,
        'method': record.method == FeedingMethod.breast ? 'breast' : 'formula',
        'startedAt': Timestamp.fromDate(started),
        'endedAt': Timestamp.fromDate(ended),
        'durationSeconds': record.duration.inSeconds,
        'targetSeconds': record.target.inSeconds,
        'extensionSeconds': record.extensions * 120,
        'breastSide': record.side?.name,
        'formulaAmountMl': record.amountMl,
        'notes': record.notes,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await _loadRemote();
    }
    activeStartedAt = null;
    activeExtensions = 0;
    await prefs?.remove('active_feed');
    notifyListeners();
  }

  Future<void> addMeasurement({
    required DateTime measuredAt,
    required double? weightKg,
    required double? lengthCm,
    String? notes,
  }) async {
    final babyId = activeBabyId;
    if (babyId == null) return;
    final item = Measurement(
      id: _id(),
      babyId: babyId,
      measuredAt: measuredAt.toUtc(),
      weightKg: weightKg,
      lengthCm: lengthCm,
      notes: notes,
    );
    if (demoMode) {
      measurements = [item, ...measurements];
      await _saveDemo();
    } else {
      await _babyRef(babyId).collection('measurements').doc(item.id).set({
        'createdBy': user!.uid,
        'measuredAt': Timestamp.fromDate(item.measuredAt),
        'weightKg': weightKg,
        'lengthCm': lengthCm,
        'notes': notes,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await _loadRemote();
    }
    notifyListeners();
  }

  Future<void> restoreActive() async {
    final raw = prefs?.getString('active_feed');
    if (raw == null) return;
    final map = jsonDecode(raw) as Map<String, dynamic>;
    if (map['babyId'] == activeBabyId) {
      activeStartedAt = DateTime.tryParse(map['startedAt'] as String);
      activeMethod = FeedingMethod.values.byName(map['method'] as String);
      activeSide = map['side'] == null
          ? null
          : BreastSide.values.byName(map['side'] as String);
      activeExtensions = map['extensions'] as int? ?? 0;
    }
  }

  Future<void> _persistActive() => prefs!.setString(
    'active_feed',
    jsonEncode({
      'babyId': activeBabyId,
      'startedAt': activeStartedAt?.toIso8601String(),
      'method': activeMethod.name,
      'side': activeSide?.name,
      'extensions': activeExtensions,
    }),
  );
  String _id() =>
      '${DateTime.now().microsecondsSinceEpoch}-${Random().nextInt(9999)}';

  Future<void> _saveDemo() => prefs!.setString(
    'demo_data',
    jsonEncode({
      'babies': babies
          .map(
            (b) => {
              'id': b.id,
              'name': b.name,
              'dob': b.dateOfBirth.toIso8601String(),
              'sex': b.sex.name,
            },
          )
          .toList(),
      'feeds': feeds
          .map(
            (f) => {
              'id': f.id,
              'babyId': f.babyId,
              'method': f.method.name,
              'started': f.startedAt.toIso8601String(),
              'ended': f.endedAt.toIso8601String(),
              'duration': f.duration.inSeconds,
              'target': f.target.inSeconds,
              'extensions': f.extensions,
              'side': f.side?.name,
              'amount': f.amountMl,
              'notes': f.notes,
            },
          )
          .toList(),
      'measurements': measurements
          .map(
            (m) => {
              'id': m.id,
              'babyId': m.babyId,
              'at': m.measuredAt.toIso8601String(),
              'weight': m.weightKg,
              'length': m.lengthCm,
              'notes': m.notes,
            },
          )
          .toList(),
    }),
  );
  void _loadDemo(String raw) {
    final map = jsonDecode(raw) as Map<String, dynamic>;
    babies = ((map['babies'] as List?) ?? []).map((x) {
      final b = x as Map<String, dynamic>;
      return Baby(
        id: b['id'] as String,
        name: b['name'] as String,
        dateOfBirth: DateTime.parse(b['dob'] as String),
        sex: BabySex.values.byName(b['sex'] as String),
      );
    }).toList();
    feeds = ((map['feeds'] as List?) ?? []).map((x) {
      final f = x as Map<String, dynamic>;
      return FeedRecord(
        id: f['id'] as String,
        babyId: f['babyId'] as String,
        method: FeedingMethod.values.byName(f['method'] as String),
        startedAt: DateTime.parse(f['started'] as String),
        endedAt: DateTime.parse(f['ended'] as String),
        duration: Duration(seconds: f['duration'] as int),
        target: Duration(seconds: f['target'] as int),
        extensions: f['extensions'] as int,
        side: f['side'] == null
            ? null
            : BreastSide.values.byName(f['side'] as String),
        amountMl: (f['amount'] as num?)?.toDouble(),
        notes: f['notes'] as String?,
      );
    }).toList();
    measurements = ((map['measurements'] as List?) ?? []).map((x) {
      final m = x as Map<String, dynamic>;
      return Measurement(
        id: m['id'] as String,
        babyId: m['babyId'] as String,
        measuredAt: DateTime.parse(m['at'] as String),
        weightKg: (m['weight'] as num?)?.toDouble(),
        lengthCm: (m['length'] as num?)?.toDouble(),
        notes: m['notes'] as String?,
      );
    }).toList();
    activeBabyId ??= babies.firstOrNull?.id;
  }

  DateTime _time(Object? v) => (v as Timestamp).toDate().toUtc();

  Baby _babyFromMap(String id, Map<String, dynamic> m) => Baby(
    id: id,
    name: m['name'] as String,
    dateOfBirth: DateTime.parse(m['dateOfBirth'] as String),
    sex: BabySex.values.byName(m['sex'] as String),
    archived: m['archivedAt'] != null,
  );
  FeedRecord _feedFromMap(String id, Map<String, dynamic> m) => FeedRecord(
    id: id,
    babyId: activeBabyId!,
    method: m['method'] == 'breast'
        ? FeedingMethod.breast
        : FeedingMethod.formula,
    startedAt: _time(m['startedAt']),
    endedAt: _time(m['endedAt']),
    duration: Duration(seconds: m['durationSeconds'] as int),
    target: Duration(seconds: m['targetSeconds'] as int),
    extensions: ((m['extensionSeconds'] as int?) ?? 0) ~/ 120,
    side: m['breastSide'] == null
        ? null
        : BreastSide.values.byName(m['breastSide'] as String),
    amountMl: (m['formulaAmountMl'] as num?)?.toDouble(),
    notes: m['notes'] as String?,
  );
  Measurement _measurementFromMap(String id, Map<String, dynamic> m) =>
      Measurement(
        id: id,
        babyId: activeBabyId!,
        measuredAt: _time(m['measuredAt']),
        weightKg: (m['weightKg'] as num?)?.toDouble(),
        lengthCm: (m['lengthCm'] as num?)?.toDouble(),
        notes: m['notes'] as String?,
      );
}
