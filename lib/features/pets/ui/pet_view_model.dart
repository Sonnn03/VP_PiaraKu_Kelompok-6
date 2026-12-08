import 'package:flutter/foundation.dart';

import '../../../core/models/action_result.dart';
import '../../../core/models/pet.dart';
import '../../achievements/domain/achievement_tracker.dart';
import '../../expeditions/data/expedition_repository.dart';
import '../../shop/data/inventory_repository.dart';
import '../../wallet/data/wallet_repository.dart';
import '../data/game_clock_repository.dart';
import '../data/pet_repository.dart';
import '../domain/adopt_pet_use_case.dart';
import '../domain/advance_time_use_case.dart';
import '../domain/feed_pet_use_case.dart';
import '../domain/pet_rules.dart';

/// ViewModel untuk Modul A (UI-01 FirstNameScreen dan UI-02 PetScreen).
/// NFR-ARS-01 s.d. NFR-ARS-03: Menerima seluruh dependensi lewat constructor.
class PetViewModel extends ChangeNotifier {
  PetViewModel({
    required PetRepository petRepository,
    required GameClockRepository clockRepository,
    required InventoryRepository inventoryRepository,
    required WalletRepository walletRepository,
    required ExpeditionRepository expeditionRepository,
    required AchievementTracker achievementTracker,
    required AdvanceTimeUseCase advanceTimeUseCase,
    required FeedPetUseCase feedPetUseCase,
    required AdoptPetUseCase adoptPetUseCase,
  })  : _petRepository = petRepository,
        _clockRepository = clockRepository,
        _inventoryRepository = inventoryRepository,
        _walletRepository = walletRepository,
        _expeditionRepository = expeditionRepository,
        _achievementTracker = achievementTracker,
        _advanceTimeUseCase = advanceTimeUseCase,
        _feedPetUseCase = feedPetUseCase,
        _adoptPetUseCase = adoptPetUseCase {
    _petRepository.addListener(_onDependencyChanged);
    _clockRepository.addListener(_onDependencyChanged);
    _inventoryRepository.addListener(_onDependencyChanged);
    _expeditionRepository.addListener(_onDependencyChanged);
  }

  final PetRepository _petRepository;
  final GameClockRepository _clockRepository;
  final InventoryRepository _inventoryRepository;
  final WalletRepository _walletRepository;
  final ExpeditionRepository _expeditionRepository;
  final AchievementTracker _achievementTracker;
  final AdvanceTimeUseCase _advanceTimeUseCase;
  final FeedPetUseCase _feedPetUseCase;
  final AdoptPetUseCase _adoptPetUseCase;

  bool _isBusy = false;
  bool get isBusy => _isBusy;

  List<Pet> get pets => _petRepository.pets;
  Pet? get selectedPet => _petRepository.selectedPet;
  String? get selectedPetId => _petRepository.selectedPetId;
  bool get hasInitializedFirstPet => _petRepository.hasInitializedFirstPet;
  int get currentHour => _clockRepository.currentHour;
  int get currentDay => _clockRepository.currentDay;

  /// Mengembalikan jam selesai ekspedisi jika [petId] sedang berekspedisi, atau null.
  int? expeditionEndHourFor(String petId) {
    return _expeditionRepository.getActiveExpeditionEndHour(petId);
  }

  bool isPetOnExpedition(String petId) {
    return _expeditionRepository.isPetOnExpedition(petId);
  }

  /// Daftar item di inventaris yang bisa dipakai untuk aksi Beri Makan.
  List<InventoryItemEntry> get feedableInventoryItems {
    const feedableIds = [
      PetRules.itemIdBiskuit,
      PetRules.itemIdIkanBakar,
      PetRules.itemIdObat,
      PetRules.itemIdVitamin,
    ];
    return feedableIds
        .map(
          (id) => InventoryItemEntry(
            itemId: id,
            name: _displayNameForItem(id),
            quantity: _inventoryRepository.getQuantity(id),
          ),
        )
        .toList();
  }

  void selectPet(String petId) {
    _petRepository.selectPet(petId);
  }

  /// Aksi Main / Play (FR-PET-02, FR-PET-03).
  Future<ActionResult> play() async {
    final pet = selectedPet;
    if (pet == null) {
      return ActionResult.failure('Belum ada peliharaan');
    }
    if (_expeditionRepository.isPetOnExpedition(pet.id)) {
      return ActionResult.failure(PetRules.msgOnExpedition);
    }
    if (pet.status == PetStatus.sakit) {
      return ActionResult.failure(PetRules.msgSick);
    }
    if (pet.energy < PetRules.playMinEnergy) {
      return ActionResult.failure(PetRules.msgTooTired);
    }

    final hasBola = _inventoryRepository.getQuantity(PetRules.itemIdBola) > 0;
    final happinessGain = hasBola
        ? PetRules.playHappinessGainWithBola
        : PetRules.playHappinessGain;
    final coinsEarned = PetRules.playCoinsForStage(pet.stage);

    final updatedPet = pet.copyWith(
      happiness: PetRules.clampStat(pet.happiness + happinessGain),
      energy: PetRules.clampStat(pet.energy - PetRules.playEnergyCost),
      hunger: PetRules.clampStat(pet.hunger + PetRules.playHungerGain),
      cp: pet.cp + PetRules.playCpGain,
    );

    await _petRepository.updatePet(updatedPet, _clockRepository.currentHour);
    await _walletRepository.addCoins(
      coinsEarned,
      PetRules.playTransactionDescription,
      _clockRepository.currentHour,
    );
    await _achievementTracker.onPetPlayed(pet: updatedPet);

    return ActionResult.success();
  }

  /// Aksi Tidur / Sleep 3 jam (FR-PET-04).
  Future<ActionResult> sleep() async {
    final pet = selectedPet;
    if (pet == null) {
      return ActionResult.failure('Belum ada peliharaan');
    }
    return _runBusy(() => _advanceTimeUseCase.sleep(pet.id));
  }

  /// Aksi Lewati 1 Jam / Skip 1 hour (FR-WKT-01).
  Future<ActionResult> skipOneHour() {
    return _runBusy(_advanceTimeUseCase.skipOneHour);
  }

  /// Aksi Beri Makan / Obat / Vitamin (FR-PET-05, FR-PET-06).
  Future<ActionResult> feed(String itemId) async {
    final pet = selectedPet;
    if (pet == null) {
      return ActionResult.failure('Belum ada peliharaan');
    }
    return _runBusy(
      () => _feedPetUseCase(petId: pet.id, itemId: itemId),
    );
  }

  /// Aksi Adopsi peliharaan baru atau penamaan pertama (UI-01, FR-PET-07, FR-PET-08).
  Future<ActionResult> adopt(String name) {
    return _runBusy(() => _adoptPetUseCase(name));
  }

  Future<ActionResult> _runBusy(Future<ActionResult> Function() action) async {
    if (_isBusy) {
      return ActionResult.failure('Sedang memproses...');
    }
    _isBusy = true;
    notifyListeners();
    try {
      return await action();
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  void _onDependencyChanged() {
    notifyListeners();
  }

  String _displayNameForItem(String itemId) {
    switch (itemId) {
      case PetRules.itemIdBiskuit:
        return 'Biskuit';
      case PetRules.itemIdIkanBakar:
        return 'Ikan Bakar';
      case PetRules.itemIdObat:
        return 'Obat';
      case PetRules.itemIdVitamin:
        return 'Vitamin';
      default:
        return itemId;
    }
  }

  @override
  void dispose() {
    _petRepository.removeListener(_onDependencyChanged);
    _clockRepository.removeListener(_onDependencyChanged);
    _inventoryRepository.removeListener(_onDependencyChanged);
    _expeditionRepository.removeListener(_onDependencyChanged);
    super.dispose();
  }
}

/// Model tampilan sederhana untuk daftar item makan di UI-02.
class InventoryItemEntry {
  const InventoryItemEntry({
    required this.itemId,
    required this.name,
    required this.quantity,
  });

  final String itemId;
  final String name;
  final int quantity;
}
