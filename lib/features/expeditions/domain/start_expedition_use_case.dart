import 'package:afl_3/core/models/action_result.dart';
import 'package:afl_3/features/expeditions/data/expedition_repository.dart';
import 'package:afl_3/features/expeditions/domain/destination.dart';
import 'package:afl_3/features/expeditions/domain/expedition_rules.dart';
import 'package:afl_3/features/pets/data/game_clock_repository.dart';
import 'package:afl_3/features/pets/data/pet_repository.dart';
import 'package:afl_3/core/models/action_result.dart';
import 'package:afl_3/core/models/pet.dart';
/// FR-EKS-02 / FR-EKS-03 berangkat ekspedisi.
///
/// Memakai lebih dari satu repository (pet, jam, ekspedisi), jadi logikanya
/// ada di use-case (NFR-ARS-05). Tidak menghubungi server.
class StartExpeditionUseCase {
  StartExpeditionUseCase({
    required PetRepository pets,
    required GameClockRepository clock,
    required ExpeditionRepository expeditions,
  })  : _pets = pets,
        _clock = clock,
        _expeditions = expeditions;

  final PetRepository _pets;
  final GameClockRepository _clock;
  final ExpeditionRepository _expeditions;

  // Pet yang sedang diproses: mencegah dua pemanggilan berurutan cepat untuk
  // pet yang sama lolos pemeriksaan sebelum ekspedisi pertama tercatat.
  final Set<String> _inProgress = {};

  /// Mencari pet berdasarkan id dari daftar milik PetRepository.
  Pet? _findPet(String petId) {
    for (final pet in _pets.pets) {
      if (pet.id == petId) return pet;
    }
    return null;
  }

  Future<ActionResult> execute({
    required String petId,
    required Destination destination,
  }) async {
    if (!_inProgress.add(petId)) {
      return ActionResult.failure(ExpeditionRules.busyMessage);
    }
    try {
      final pet = _findPet(petId);
      if (pet == null) {
        return ActionResult.failure(ExpeditionRules.petNotFoundMessage);
      }

      final rejection = ExpeditionRules.departureRejection(
        pet: pet,
        destination: destination,
        isOnExpedition: _expeditions.isOnExpedition(petId),
      );
      if (rejection != null) return ActionResult.failure(rejection);

      // Semua syarat lolos: energi berkurang sebesar jumlah energi yang diperlukan, lalu
      // ekspedisi dicatat (pet, tujuan, jam mulai, jam selesai).
      final updated = pet.copyWith(energy: pet.energy - destination.energyCost);
      await _pets.replaceAllPets([
        for (final p in _pets.pets) p.id == petId ? updated : p,
      ]);
      await _expeditions.startExpedition(
        petId: petId,
        destination: destination,
        startHour: _clock.currentHour,
      );
      return ActionResult.success(
        '${pet.name} berangkat ke ${destination.name}',
      );
    } finally {
      _inProgress.remove(petId);
    }
  }
}