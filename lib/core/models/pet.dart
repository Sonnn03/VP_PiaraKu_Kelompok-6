import '../../features/pets/domain/pet_rules.dart';
import 'pet_stage.dart';
import 'pet_status.dart';

// Supaya file yang mengimpor pet.dart otomatis mengenal kedua enum.
export 'pet_stage.dart';
export 'pet_status.dart';

/// Model pet. Immutable, diubah lewat copyWith (NFR-ARS-11).
class Pet {
  const Pet({
    required this.id,
    required this.name,
    required this.hunger,
    required this.happiness,
    required this.energy,
    required this.age,
    required this.cp,
    required this.sickHours,
  });

  /// Pet baru (juga untuk adopsi) dengan stat awal dari PetRules.
  factory Pet.newborn({required String id, required String name}) {
    return Pet(
      id: id,
      name: name,
      hunger: PetRules.initialHunger,
      happiness: PetRules.initialHappiness,
      energy: PetRules.initialEnergy,
      age: PetRules.initialAge,
      cp: PetRules.initialCp,
      sickHours: PetRules.initialSickHours,
    );
  }

  factory Pet.fromJson(Map<String, dynamic> json) {
    return Pet(
      id: json['id'] as String,
      name: json['name'] as String,
      hunger: PetRules.clampStat(json['hunger'] as int),
      happiness: PetRules.clampStat(json['happiness'] as int),
      energy: PetRules.clampStat(json['energy'] as int),
      age: json['age'] as int,
      cp: json['cp'] as int,
      sickHours: json['sickHours'] as int,
    );
  }

  final String id;
  final String name;
  final int hunger;
  final int happiness;
  final int energy;
  final int age; // dalam jam
  final int cp; // Care Points
  final int sickHours; // jam sakit berturut-turut

  /// Status diturunkan, dicek dari atas ke bawah.
  PetStatus get status {
    if (hunger >= PetRules.sickHungerThreshold ||
        happiness <= PetRules.sickHappinessThreshold) {
      return PetStatus.sakit;
    }
    if (hunger >= PetRules.hungryHungerThreshold) return PetStatus.lapar;
    if (energy <= PetRules.tiredEnergyThreshold) return PetStatus.lelah;
    return PetStatus.sehat;
  }

  /// Stage diturunkan dari umur dan CP.
  PetStage get stage {
    if (age >= PetRules.adultMinAgeHours && cp >= PetRules.adultMinCp) {
      return PetStage.dewasa;
    }
    if (age >= PetRules.teenMinAgeHours) return PetStage.remaja;
    return PetStage.bayi;
  }

  Pet copyWith({
    String? name,
    int? hunger,
    int? happiness,
    int? energy,
    int? age,
    int? cp,
    int? sickHours,
  }) {
    return Pet(
      id: id,
      name: name ?? this.name,
      hunger: PetRules.clampStat(hunger ?? this.hunger),
      happiness: PetRules.clampStat(happiness ?? this.happiness),
      energy: PetRules.clampStat(energy ?? this.energy),
      age: age ?? this.age,
      cp: cp ?? this.cp,
      sickHours: sickHours ?? this.sickHours,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'hunger': hunger,
        'happiness': happiness,
        'energy': energy,
        'age': age,
        'cp': cp,
        'sickHours': sickHours,
      };
}