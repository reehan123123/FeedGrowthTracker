import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/feed_alarm.dart';
import 'core/models.dart';
import 'core/timer_engine.dart';

class AppController extends ChangeNotifier {
  AppController({this.client});
  SupabaseClient? client;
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
    final url = const String.fromEnvironment('SUPABASE_URL');
    final key = const String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
    if (url.isNotEmpty && key.isNotEmpty) {
      try {
        await Supabase.initialize(url: url, publishableKey: key);
        client = Supabase.instance.client;
        user = client!.auth.currentUser;
        client!.auth.onAuthStateChange.listen((event) {
          user = event.session?.user;
          if (user != null) _loadRemote();
          notifyListeners();
        });
        if (user != null) await _loadRemote();
      } catch (_) {
        // The UI remains usable in local mode when configuration is invalid.
      }
    }
    loading = false;
    notifyListeners();
  }

  SupabaseClient? get supabase => client;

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
      supabase!.auth.signInWithPassword(email: email, password: password);
  Future<void> signUp(String email, String password) =>
      supabase!.auth.signUp(email: email, password: password);
  Future<void> signOut() async {
    if (demoMode) {
      demoMode = false;
      user = null;
    } else {
      await supabase!.auth.signOut();
    }
    notifyListeners();
  }

  Future<void> _loadRemote() async {
    if (user == null || supabase == null) return;
    final rows = await supabase!
        .from('babies')
        .select()
        .eq('owner_id', user!.id);
    babies = rows.map<Baby>(_babyFromMap).where((b) => !b.archived).toList();
    activeBabyId ??= babies.firstOrNull?.id;
    if (activeBabyId != null) {
      final feedRows = await supabase!
          .from('feeding_sessions')
          .select()
          .eq('baby_id', activeBabyId!)
          .order('started_at', ascending: false);
      feeds = feedRows.map<FeedRecord>(_feedFromMap).toList();
      final measurementRows = await supabase!
          .from('baby_measurements')
          .select()
          .eq('baby_id', activeBabyId!)
          .order('measured_at', ascending: false);
      measurements = measurementRows
          .map<Measurement>(_measurementFromMap)
          .toList();
    }
    final profile = await supabase!
        .from('profiles')
        .select('is_super_admin')
        .eq('id', user!.id)
        .maybeSingle();
    isAdmin = profile?['is_super_admin'] == true;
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
      await supabase!.from('babies').insert({
        'id': baby.id,
        'owner_id': user!.id,
        'name': baby.name,
        'date_of_birth': DateFormat('yyyy-MM-dd').format(dateOfBirth),
        'sex': sex.name,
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
      await supabase!.from('feeding_sessions').insert({
        'id': record.id,
        'baby_id': babyId,
        'created_by': user!.id,
        'method': record.method == FeedingMethod.breast ? 'breast' : 'formula',
        'started_at': started.toIso8601String(),
        'ended_at': ended.toIso8601String(),
        'duration_seconds': record.duration.inSeconds,
        'target_seconds': record.target.inSeconds,
        'extension_seconds': record.extensions * 120,
        'breast_side': record.side?.name,
        'formula_amount_ml': record.amountMl,
        'notes': record.notes,
        'idempotency_key': record.id,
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
      await supabase!.from('baby_measurements').insert({
        'id': item.id,
        'baby_id': babyId,
        'created_by': user!.id,
        'measured_at': item.measuredAt.toIso8601String(),
        'weight_kg': weightKg,
        'length_cm': lengthCm,
        'notes': notes,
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

  Baby _babyFromMap(Map<String, dynamic> m) => Baby(
    id: m['id'] as String,
    name: m['name'] as String,
    dateOfBirth: DateTime.parse(m['date_of_birth'] as String),
    sex: BabySex.values.byName(m['sex'] as String),
    archived: m['archived_at'] != null,
  );
  FeedRecord _feedFromMap(Map<String, dynamic> m) => FeedRecord(
    id: m['id'] as String,
    babyId: m['baby_id'] as String,
    method: m['method'] == 'breast'
        ? FeedingMethod.breast
        : FeedingMethod.formula,
    startedAt: DateTime.parse(m['started_at'] as String),
    endedAt: DateTime.parse(m['ended_at'] as String),
    duration: Duration(seconds: m['duration_seconds'] as int),
    target: Duration(seconds: m['target_seconds'] as int),
    extensions: ((m['extension_seconds'] as int?) ?? 0) ~/ 120,
    side: m['breast_side'] == null
        ? null
        : BreastSide.values.byName(m['breast_side'] as String),
    amountMl: (m['formula_amount_ml'] as num?)?.toDouble(),
    notes: m['notes'] as String?,
  );
  Measurement _measurementFromMap(Map<String, dynamic> m) => Measurement(
    id: m['id'] as String,
    babyId: m['baby_id'] as String,
    measuredAt: DateTime.parse(m['measured_at'] as String),
    weightKg: (m['weight_kg'] as num?)?.toDouble(),
    lengthCm: (m['length_cm'] as num?)?.toDouble(),
    notes: m['notes'] as String?,
  );
}
