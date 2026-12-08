import '../../../core/models/action_result.dart';
import '../../../core/models/pet.dart';
import '../../achievements/domain/achievement_tracker.dart';
import '../../wallet/data/wallet_repository.dart';
import '../data/game_clock_repository.dart';
import '../data/pet_repository.dart';
import 'pet_rules.dart';

/// Use case untuk membuat peliharaan pertama (UI-01) dan mengadopsi peliharaan baru (FR-PET-07, FR-PET-08).
class AdoptPetUseCase {
  AdoptPetUseCase({
    required PetRepository petRepository,
    required GameClockRepository clockRepository,
    required WalletRepository walletRepository,
    required AchievementTracker achievementTracker,
  })  : _petRepository = petRepository,
        _clockRepository = clockRepository,
        _walletRepository = walletRepository,
        _achievementTracker = achievementTracker;

  final PetRepository _petRepository;
  final GameClockRepository _clockRepository;
  final WalletRepository _walletRepository;
  final AchievementTracker _achievementTracker;

  Future<ActionResult> call(String rawName) async {
    final name = rawName.trim();
    if (name.length < PetRules.minNameLength ||
        name.length > PetRules.maxNameLength) {
      return ActionResult.failure(PetRules.msgInvalidPetName);
    }

    final existingPets = _petRepository.pets;
    final duplicate = existingPets.any(
      (p) => p.name.toLowerCase() == name.toLowerCase(),
    );
    if (duplicate) {
      return ActionResult.failure(PetRules.msgDuplicatePetName);
    }

    // FR-PET-08 & UI-01: Jika belum ada peliharaan (awal main atau semua kabur), gratis tanpa syarat.
    final isFreeAdoption = existingPets.isEmpty;

    if (!isFreeAdoption) {
      // FR-PET-07: Cek berurutan
      if (existingPets.length >= PetRules.maxPets) {
        return ActionResult.failure(PetRules.msgMaxPets);
      }

      final hasTeenOrAdult = existingPets.any(
        (p) => p.stage == PetStage.remaja || p.stage == PetStage.dewasa,
      );
      if (!hasTeenOrAdult) {
        return ActionResult.failure(PetRules.msgNeedTeenPet);
      }

      if (_walletRepository.balance < PetRules.adoptCost) {
        return ActionResult.failure(PetRules.msgNotEnoughCoins);
      }

      await _walletRepository.deductCoins(
        PetRules.adoptCost,
        PetRules.adoptDescription(name),
        _clockRepository.currentHour,
      );
    }

    final newPet = Pet(
      id: 'pet_${DateTime.now().microsecondsSinceEpoch}',
      name: name,
      hunger: PetRules.initialHunger,
      happiness: PetRules.initialHappiness,
      energy: PetRules.initialEnergy,
      age: PetRules.initialAge,
      cp: PetRules.initialCp,
      sickHours: PetRules.initialSickHours,
    );

    await _petRepository.addPet(newPet);
    _petRepository.selectPet(newPet.id);

    // FR-PCP-02: Evaluasi pencapaian Keluarga Besar
    await _achievementTracker.onPetAdopted(
      totalPets: _petRepository.pets.length,
    );

    return ActionResult.success();
  }
}
