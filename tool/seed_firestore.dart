// Writes the synthetic demo data (lib/core/demo_seed.dart) to Firestore so it
// can be previewed on a phone. Every baby is flagged `seed: true`, so the
// Super Admin "Clear demo data" action removes exactly these records.
//
// Usage (PowerShell):
//   $env:FIREBASE_ACCESS_TOKEN = '<OAuth access token with Firestore access>'
//   dart run tool/seed_firestore.dart <ownerUid> [projectId]
//
// The token is read from the environment and never printed or stored.
import 'dart:convert';
import 'dart:io';

import 'package:feed_growth_tracker/core/demo_seed.dart';
import 'package:feed_growth_tracker/core/models.dart';

Map<String, Object> _s(String v) => {'stringValue': v};
Map<String, Object> _t(DateTime v) => {
  'timestampValue': v.toUtc().toIso8601String(),
};
Map<String, Object> _i(int v) => {'integerValue': '$v'};
Map<String, Object> _d(double v) => {'doubleValue': v};
Map<String, Object> _b(bool v) => {'booleanValue': v};
const _null = {'nullValue': null};

Future<void> main(List<String> args) async {
  final token = Platform.environment['FIREBASE_ACCESS_TOKEN'];
  if (args.isEmpty || token == null || token.isEmpty) {
    stderr.writeln(
      'Usage: set FIREBASE_ACCESS_TOKEN, then '
      'dart run tool/seed_firestore.dart <ownerUid> [projectId]',
    );
    exit(64);
  }
  final owner = args[0];
  final project = args.length > 1 ? args[1] : 'feedgrowth-tracker-2026';
  final root = 'projects/$project/databases/(default)/documents';
  final seed = DemoSeed.generate();
  final writes = <Map<String, Object?>>[];

  Map<String, Object?> doc(String path, Map<String, Object> fields) => {
    'update': {'name': '$root/$path', 'fields': fields},
  };

  for (final b in seed.babies) {
    writes.add(
      doc('babies/${b.id}', {
        'ownerId': _s(owner),
        'name': _s(b.name),
        'dateOfBirth': _s(b.dateOfBirth.toIso8601String().substring(0, 10)),
        'sex': _s(b.sex.name),
        'archivedAt': _null,
        'createdAt': _t(DateTime.now()),
        'seed': _b(true),
      }),
    );
  }
  for (final f in seed.feeds) {
    writes.add(
      doc('babies/${f.babyId}/feedingSessions/${f.id}', {
        'createdBy': _s(owner),
        'method': _s(f.method.name),
        'startedAt': _t(f.startedAt),
        'endedAt': _t(f.endedAt),
        'durationSeconds': _i(f.duration.inSeconds),
        'targetSeconds': _i(f.target.inSeconds),
        'extensionSeconds': _i(f.extensions * 120),
        'breastSide': f.method == FeedingMethod.breast && f.side != null
            ? _s(f.side!.name)
            : _null,
        'formulaAmountMl': f.amountMl == null ? _null : _d(f.amountMl!),
        'notes': _null,
        'createdAt': _t(f.startedAt),
      }),
    );
  }
  for (final m in seed.measurements) {
    writes.add(
      doc('babies/${m.babyId}/measurements/${m.id}', {
        'createdBy': _s(owner),
        'measuredAt': _t(m.measuredAt),
        'weightKg': m.weightKg == null ? _null : _d(m.weightKg!),
        'lengthCm': m.lengthCm == null ? _null : _d(m.lengthCm!),
        'notes': _null,
        'createdAt': _t(m.measuredAt),
      }),
    );
  }

  final client = HttpClient();
  final uri = Uri.parse(
    'https://firestore.googleapis.com/v1/projects/$project/databases/(default)/documents:commit',
  );
  var sent = 0;
  for (var i = 0; i < writes.length; i += 450) {
    final chunk = writes.sublist(i, (i + 450).clamp(0, writes.length));
    final req = await client.postUrl(uri);
    req.headers
      ..set('Authorization', 'Bearer $token')
      ..set('Content-Type', 'application/json');
    req.write(jsonEncode({'writes': chunk}));
    final res = await req.close();
    final body = await res.transform(utf8.decoder).join();
    if (res.statusCode != 200) {
      stderr.writeln(
        'Commit failed (${res.statusCode}): '
        '${body.substring(0, body.length.clamp(0, 400))}',
      );
      exit(1);
    }
    sent += chunk.length;
    stdout.writeln('Wrote $sent / ${writes.length}');
  }
  client.close();
  stdout.writeln(
    'Seeded ${seed.babies.length} babies, ${seed.feeds.length} feeds, '
    '${seed.measurements.length} measurements for $owner.',
  );
}
