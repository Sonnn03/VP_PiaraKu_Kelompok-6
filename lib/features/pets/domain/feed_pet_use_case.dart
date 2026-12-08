import '../../../core/models/action_result.dart';
import '../../../core/models/pet.dart';
import '../../achievements/domain/achievement_tracker.dart';
import '../../expeditions/data/expedition_repository.dart';
import '../../shop/data/inventory_repository.dart';
import '../data/game_clock_repository.dart';
import '../data/pet_repository.dart';
import 'pet_rules.dart';

/// Use case untuk memberi makan, obat, atau vitamin pada peliharaan (FR-PET-02, FR-PET-05, FR-PET-06).
class FeedPetUseCase {
  FeedPetUseCase({
    required PetRepository petRepository,
    required GameClockRepository clockRepository,
    required InventoryRepository inventoryRepository,
    required ExpeditionRepository expeditionRepository,
    required AchievementTracker achievementTracker,
  })  : _petRepository = petRepository,
        _clockRepository = clockRepository,
        _inventoryRepository = inventoryRepository,
        _expeditionRepository = expeditionRepository,
        _achievementTracker = achievementTracker;

  final PetRepository _petRepository;
  final GameClockRepository _clockRepository;
  final InventoryRepository _inventoryRepository;
  final ExpeditionRepository _expeditionRepository;
  final AchievementTracker _achievementTracker;

  Future<ActionResult> call({
    required String petId,
    required String itemId,
  }) async {
    final pet = _petRepository.pets.where((p) => p.id == petId).firstOrNull;
    if (pet == null) {
      return ActionResult.failure('Peliharaan tidak ditemukan');
    }

    // FR-PET-02: Peliharaan dalam ekspedisi tidak bisa diberi aksi apa pun.
    if (_expeditionRepository.isPetOnExpedition(pet.id)) {
      return ActionResult.failure(PetRules.msgOnExpedition);
    }

    // FR-PET-05: Cek berurutan dan berhenti pada penolakan pertama.
    // (1) Item tidak ada di inventaris -> "Barang habis"
    if (_inventoryRepository.getQuantity(itemId) <= 0) {
      return ActionResult.failure(PetRules.msgOutOfStock);
    }

    final isMedicine = itemId == PetRules.itemIdObat;
    final isFood = itemId == PetRules.itemIdBiskuit ||
        itemId == PetRules.itemIdIkanBakar;
    final isVitamin = itemId == PetRules.itemIdVitamin;

    // (2) Sakit dan item bukan Obat -> "Sedang sakit, beri Obat dulu"
    if (pet.status == PetStatus.sakit && !isMedicine) {
      return ActionResult.failure(PetRules.msgSickGiveMedicineFirst);
    }

    // (3) Tidak Sakit dan item adalah Obat -> "Tidak sedang sakit"
    if (pet.status != PetStatus.sakit && isMedicine) {
      return ActionResult.failure(PetRules.msgNotSick);
    }

    // (4) Item adalah makanan dan Hunger < 10 -> "Masih kenyang"
    if (isFood && pet.hunger < PetRules.feedFullHungerThreshold) {
      return ActionResult.failure(PetRules.msgStillFull);
    }

    // TW-03 (Picky eater): Jika Happiness >= 90, Biskuit ditolak dengan "Maunya Ikan Bakar".
    if (itemId == PetRules.itemIdBiskuit &&
        pet.happiness >= PetRules.pickyEaterHappinessThreshold) {
      return ActionResult.failure(PetRules.msgPickyEater);
    }

    // (5) Item adalah Vitamin dan sudah minum Vitamin pada hari yang sama
    final currentDay = _clockRepository.currentDay;
    if (isVitamin && _petRepository.hasUsedVitaminOnDay(pet.id, currentDay)) {
      return ActionResult.failure(PetRules.msgAlreadyHadVitaminToday);
    }

    // FR-PET-06: Terapkan efek item, kurangi stok 1, CP +1.
    final wasSick = pet.status == PetStatus.sakit;
    var nextHunger = pet.hunger;
    var nextHappiness = pet.happiness;
    var nextEnergy = pet.energy;

    switch (itemId) {
      case PetRules.itemIdBiskuit:
        nextHunger = PetRules.clampStat(
          pet.hunger + PetRules.biskuitHungerDelta,
        );
        break;
      case PetRules.itemIdIkanBakar:
        nextHunger = PetRules.clampStat(
          pet.hunger + PetRules.ikanBakarHungerDelta,
        );
        break;
      case PetRules.itemIdObat:
        nextHunger = PetRules.clampStat(pet.hunger + PetRules.obatHungerDelta);
        nextHappiness = PetRules.clampStat(
          pet.happiness + PetRules.obatHappinessDelta,
        );
        break;
      case PetRules.itemIdVitamin:
        nextEnergy = PetRules.clampStat(
          pet.energy + PetRules.vitaminEnergyDelta,
        );
        break;
      default:
        return ActionResult.failure('Item tidak dapat digunakan untuk makan');
    }

    var updatedPet = pet.copyWith(
      hunger: nextHunger,
      happiness: nextHappiness,
      energy: nextEnergy,
      cp: pet.cp + PetRules.feedCpGain,
    );

    if (updatedPet.status != PetStatus.sakit && updatedPet.sickHours != 0) {
      updatedPet = updatedPet.copyWith(sickHours: 0);
    }

    await _inventoryRepository.consumeItem(itemId);
    if (isVitamin) {
      await _petRepository.recordVitaminUsed(pet.id, currentDay);
    }
    await _petRepository.updatePet(updatedPet, pet.id as int);

    // FR-PCP-02: Evaluasi pencapaian (Sahabat Pertama, Dokter Hewan, Tumbuh Dewasa)
    await _achievementTracker.onPetFed(
      pet: updatedPet,
      itemId: itemId,
      wasSick: wasSick, petId: '',
    );

    return ActionResult.success();
  }
}
