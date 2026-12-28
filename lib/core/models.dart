enum BabySex { girl, boy, unspecified }

enum FeedingMethod { breast, formula }

enum BreastSide { left, right, both }

class Baby {
  const Baby({
    required this.id,
    required this.name,
    required this.dateOfBirth,
    required this.sex,
    this.birthWeightKg,
    this.birthLengthCm,
    this.archived = false,
    this.ownerId,
    this.seed = false,
  });

  final String id;
  final String name;
  final DateTime dateOfBirth;
  final BabySex sex;
  final double? birthWeightKg;
  final double? birthLengthCm;
  final bool archived;
  final String? ownerId;
  final bool seed;

  Baby copyWith({
    String? name,
    DateTime? dateOfBirth,
    BabySex? sex,
    bool? archived,
  }) {
    return Baby(
      id: id,
      name: name ?? this.name,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      sex: sex ?? this.sex,
      birthWeightKg: birthWeightKg,
      birthLengthCm: birthLengthCm,
      archived: archived ?? this.archived,
      ownerId: ownerId,
      seed: seed,
    );
  }
}

class FeedRecord {
  const FeedRecord({
    required this.id,
    required this.babyId,
    required this.method,
    required this.startedAt,
    required this.endedAt,
    required this.duration,
    required this.target,
    required this.extensions,
    this.side,
    this.amountMl,
    this.notes,
  });

  final String id;
  final String babyId;
  final FeedingMethod method;
  final DateTime startedAt;
  final DateTime endedAt;
  final Duration duration;
  final Duration target;
  final int extensions;
  final BreastSide? side;
  final double? amountMl;
  final String? notes;
}

class Measurement {
  const Measurement({
    required this.id,
    required this.babyId,
    required this.measuredAt,
    this.weightKg,
    this.lengthCm,
    this.notes,
  });

  final String id;
  final String babyId;
  final DateTime measuredAt;
  final double? weightKg;
  final double? lengthCm;
  final String? notes;
}

String sexLabel(BabySex sex) => switch (sex) {
  BabySex.girl => 'Girl',
  BabySex.boy => 'Boy',
  BabySex.unspecified => 'Prefer not to say',
};

String methodLabel(FeedingMethod method) =>
    method == FeedingMethod.breast ? 'Breast milk' : 'Formula milk';

String sideLabel(BreastSide side) => switch (side) {
  BreastSide.left => 'Left',
  BreastSide.right => 'Right',
  BreastSide.both => 'Both',
};

/// A signed-up account as seen by a Super Admin.
class AppUser {
  const AppUser({
    required this.uid,
    required this.email,
    this.disabled = false,
    this.createdAt,
    this.lastLoginAt,
  });

  final String uid;
  final String email;
  final bool disabled;
  final DateTime? createdAt;
  final DateTime? lastLoginAt;
}
