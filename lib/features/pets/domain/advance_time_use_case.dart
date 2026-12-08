import '../../../core/models/action_result.dart';
import '../../../core/models/pet.dart';
import '../../achievements/domain/achievement_tracker.dart';
import '../../expeditions/data/expedition_repository.dart';
import '../../wallet/data/wallet_repository.dart';
import '../data/game_clock_repository.dart';
import '../data/pet_repository.dart';
import 'pet_rules.dart';

/// Use case untuk memajukan waktu simulasi (Skip 1 hour atau Sleep 3 hours).
/// Mengimplementasikan FR-WKT-01 s.d. FR-WKT-04, FR-PET-02, FR-PET-04, FR-PET-09, dan TW-01.
class AdvanceTimeUseCase {
  AdvanceTimeUseCase({
    required PetRepository petRepository,
    required GameClockRepository clockRepository,
    required WalletRepository walletRepository,
    required ExpeditionRepository expeditionRepository,
    required AchievementTracker achievementTracker,
  })  : _petRepository = petRepository,
        _clockRepository = clockRepository,
        _walletRepository = walletRepository,
        _expeditionRepository = expeditionRepository,
        _achievementTracker = achievementTracker;

  final PetRepository _petRepository;
  final GameClockRepository _clockRepository;
  final WalletRepository _walletRepository;
  final ExpeditionRepository _expeditionRepository;
  final AchievementTracker _achievementTracker;

  /// Memajukan waktu sebanyak 1 jam (FR-WKT-01).
  Future<ActionResult> skipOneHour() {
    return _advanceHours(hours: 1);
  }

  /// Menidurkan [petId] selama 3 jam dan memajukan waktu global 3 jam (FR-PET-04).
  Future<ActionResult> sleep(String petId) async {
    final pet = _petRepository.pets.where((p) => p.id == petId).firstOrNull;
    if (pet == null) {
      return ActionResult.failure('Peliharaan tidak ditemukan');
    }
    if (_expeditionRepository.isPetOnExpedition(pet.id)) {
      return ActionResult.failure(PetRules.msgOnExpedition);
    }
    if (pet.energy >= PetRules.sleepMaxEnergy) {
      return ActionResult.failure(PetRules.msgNotSleepy);
    }

    return _advanceHours(
      hours: PetRules.sleepDurationHours,
      sleepingPetId: pet.id,
    );
  }

  Future<ActionResult> _advanceHours({
    required int hours,
    String? sleepingPetId,
  }) async {
    final runawayMessages = <String>[];

    for (var i = 0; i < hours; i++) {
      await _clockRepository.advanceOneHour();
      final newHour = _clockRepository.currentHour;

      final currentPets = _petRepository.pets;
      final updatedPets = <Pet>[];

      for (final pet in currentPets) {
        final onExpedition = _expeditionRepository.isPetOnExpedition(pet.id);

        // (1) Update stat per jam sesuai FR-WKT-03 & TW-01
        late final Pet afterStats;
        if (onExpedition) {
          afterStats = pet.copyWith(
            hunger: PetRules.clampStat(
              pet.hunger + PetRules.hungerPerHourOnExpedition,
            ),
            age: pet.age + PetRules.agePerHour,
          );
        } else if (pet.id == sleepingPetId) {
          afterStats = pet.copyWith(
            energy: PetRules.clampStat(
              pet.energy + PetRules.energyPerHourSleeping,
            ),
            hunger: PetRules.clampStat(
              pet.hunger + PetRules.hungerPerHourSleeping,
            ),
            happiness: PetRules.clampStat(
              pet.happiness + PetRules.happinessPerHourSleeping,
            ),
            age: pet.age + PetRules.agePerHour,
          );
        } else {
          afterStats = pet.copyWith(
            hunger: PetRules.clampStat(
              pet.hunger + PetRules.hungerPerHourAtHome,
            ),
            happiness: PetRules.clampStat(
              pet.happiness + PetRules.happinessPerHourAtHome,
            ),
            energy: PetRules.clampStat(
              pet.energy + PetRules.energyPerHourAtHome,
            ),
            age: pet.age + PetRules.agePerHour,
          );
        }

        // (2) Update penghitung jam sakit berturut-turut (FR-PET-09)
        final int nextSickHours;
        if (onExpedition) {
          nextSickHours = afterStats.sickHours;
        } else if (afterStats.status == PetStatus.sakit) {
          nextSickHours = afterStats.sickHours + 1;
        } else {
          nextSickHours = 0;
        }

        // (3) Proses peliharaan kabur jika sickHours mencapai 24 (FR-PET-09)
        if (nextSickHours >= PetRules.runawaySickHours) {
          runawayMessages.add(PetRules.runawayMessage(afterStats.name));
        } else {
          updatedPets.add(afterStats.copyWith(sickHours: nextSickHours));
        }
      }

      await _petRepository.replaceAllPets(updatedPets);

      // (4) Uang saku setiap kelipatan 24 jam (FR-WKT-04)
      if (newHour > 0 && newHour % PetRules.allowanceIntervalHours == 0) {
        await _walletRepository.addCoins(
          PetRules.allowanceAmount,
          PetRules.allowanceDescription,
          newHour,
        );
      }

      // (5) Tandai ekspedisi yang selesai pada jam ini (FR-EKS-04)
      await _expeditionRepository.processFinishedExpeditions(newHour);

      // (6) Evaluasi pencapaian (FR-PCP-02)
      await _achievementTracker.onTimeAdvanced(newHour);
    }

    if (runawayMessages.isNotEmpty) {
      return ActionResult.success(message: runawayMessages.join('\n'));
    }
    return ActionResult.success();
  }
}
