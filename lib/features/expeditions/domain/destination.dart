import 'package:afl_3/core/models/pet.dart';

/// Tujuan ekspedisi (hasil dari data mentah `ExpeditionService`).
/// Immutable (NFR-ARS-11).
class Destination {
  const Destination({
    required this.id,
    required this.name,
    required this.hours,
    required this.minEnergy,
    required this.energyCost,
    required this.minStage,
    required this.coinMin,
    required this.coinMax,
  });

  final String id;
  final String name;

  /// Lama ekspedisi dalam jam simulasi.
  final int hours;
  final int minEnergy;
  final int energyCost;
  final PetStage minStage;
  final int coinMin;
  final int coinMax;

  Destination copyWith({
    String? id,
    String? name,
    int? hours,
    int? minEnergy,
    int? energyCost,
    PetStage? minStage,
    int? coinMin,
    int? coinMax,
  }) {
    return Destination(
      id: id ?? this.id,
      name: name ?? this.name,
      hours: hours ?? this.hours,
      minEnergy: minEnergy ?? this.minEnergy,
      energyCost: energyCost ?? this.energyCost,
      minStage: minStage ?? this.minStage,
      coinMin: coinMin ?? this.coinMin,
      coinMax: coinMax ?? this.coinMax,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Destination &&
      other.id == id &&
      other.name == name &&
      other.hours == hours &&
      other.minEnergy == minEnergy &&
      other.energyCost == energyCost &&
      other.minStage == minStage &&
      other.coinMin == coinMin &&
      other.coinMax == coinMax;

  @override
  int get hashCode =>
      Object.hash(id, name, hours, minEnergy, energyCost, minStage, coinMin, coinMax);
}