import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

import 'package:afl_3/core/models/action_result.dart';
import 'package:afl_3/core/models/pet.dart';
import 'package:afl_3/features/expeditions/data/expedition_repository.dart';
import 'package:afl_3/features/expeditions/domain/claim_reward_use_case.dart';
import 'package:afl_3/features/expeditions/domain/destination.dart';
import 'package:afl_3/features/expeditions/domain/expedition_rules.dart';
import 'package:afl_3/features/expeditions/domain/start_expedition_use_case.dart';
import 'package:afl_3/features/pets/data/game_clock_repository.dart';
import 'package:afl_3/features/pets/data/pet_repository.dart';

enum ExpeditionLoadState { loading, ready, error }

/// Baris "ekspedisi berjalan" untuk layar (data sudah siap tampil).
class RunningExpeditionItem {
  const RunningExpeditionItem({
    required this.petName,
    required this.destinationName,
    required this.hoursRemaining,
  });

  final String petName;
  final String destinationName;
  final int hoursRemaining;
}

/// Baris "hadiah menunggu" untuk layar.
class PendingRewardItem {
  const PendingRewardItem({
    required this.id,
    required this.petName,
    required this.destinationName,
  });

  final String id;
  final String petName;
  final String destinationName;
}

/// State layar Ekspedisi (UI-05). Error dari service tidak pernah sampai ke
/// View sebagai exception; diubah menjadi pesan di sini (NFR-ARS-09).
class ExpeditionViewModel extends ChangeNotifier {
  ExpeditionViewModel({
    required ExpeditionRepository expeditions,
    required PetRepository pets,
    required GameClockRepository clock,
    required StartExpeditionUseCase startExpedition,
    required ClaimRewardUseCase claimReward,
  })  : _expeditions = expeditions,
        _pets = pets,
        _clock = clock,
        _startExpedition = startExpedition,
        _claimReward = claimReward {
    _expeditions.addListener(notifyListeners);
    _pets.addListener(notifyListeners);
    _clock.addListener(notifyListeners);
  }

  final ExpeditionRepository _expeditions;
  final PetRepository _pets;
  final GameClockRepository _clock;
  final StartExpeditionUseCase _startExpedition;
  final ClaimRewardUseCase _claimReward;

  // --- state pemuatan tujuan (FR-EKS-01) ---
  ExpeditionLoadState _loadState = ExpeditionLoadState.loading;
  String? _errorMessage;
  bool _fetching = false;

  // --- state aksi ---
  String? _selectedPetId;
  bool _isDeparting = false;
  final Set<String> _claimingIds = {};

  ExpeditionLoadState get loadState => _loadState;
  String? get errorMessage => _errorMessage;
  List<Destination> get destinations => _expeditions.destinations;

  List<Pet> get pets => _pets.pets;

  /// Pet terpilih; bila belum memilih (atau pet-nya sudah tidak ada), pet pertama.
  Pet? get selectedPet {
    final all = _pets.pets;
    if (all.isEmpty) return null;
    for (final p in all) {
      if (p.id == _selectedPetId) return p;
    }
    return all.first;
  }

  bool get isDeparting => _isDeparting;
  bool isClaiming(String rewardId) => _claimingIds.contains(rewardId);

  int get currentHour => _clock.currentHour;

  List<RunningExpeditionItem> get runningExpeditions => [
        for (final e in _expeditions.runningExpeditions)
          RunningExpeditionItem(
            petName: _petName(e.petId),
            destinationName: e.destinationName,
            hoursRemaining: e.hoursRemaining(_clock.currentHour),
          ),
      ];

  List<PendingRewardItem> get pendingRewards => [
        for (final r in _expeditions.pendingRewards)
          PendingRewardItem(
            id: r.id,
            petName: _petName(r.petId),
            destinationName: r.destinationName,
          ),
      ];

  String _petName(String petId) {
    for (final pet in _pets.pets) {
      if (pet.id == petId) return pet.name;
    }
    return 'Peliharaan';
  }

  void selectPet(String petId) {
    _selectedPetId = petId;
    notifyListeners();
  }

  /// Memuat tujuan dari server. Dipanggil setiap kali layar Ekspedisi dibuka
  /// dan saat Retry (FR-EKS-01). Pemanggilan saat pemuatan masih berjalan
  /// diabaikan.
  Future<void> loadDestinations() async {
    if (_fetching) return;
    _fetching = true;
    _loadState = ExpeditionLoadState.loading;
    _errorMessage = null;
    notifyListeners();
    try {
      await _expeditions.fetchDestinations();
      _loadState = ExpeditionLoadState.ready;
    } on Object {
      _loadState = ExpeditionLoadState.error;
      _errorMessage = ExpeditionRules.loadFailedMessage;
    } finally {
      _fetching = false;
    }
    notifyListeners();
  }

  /// Berangkat dengan pet terpilih. Hasilnya (pesan penolakan/berhasil)
  /// dikembalikan untuk ditampilkan sebagai SnackBar oleh View.
  Future<ActionResult> depart(Destination destination) async {
    final pet = selectedPet;
    if (pet == null) return ActionResult.failure(ExpeditionRules.noPetMessage);
    if (_isDeparting) return ActionResult.failure(ExpeditionRules.busyMessage);
    _isDeparting = true;
    notifyListeners();
    try {
      return await _startExpedition.execute(
        petId: pet.id,
        destination: destination,
      );
    } on Object catch (error, stackTrace) {
      developer.log('Gagal berangkat', error: error, stackTrace: stackTrace);
      return ActionResult.failure(ExpeditionRules.unexpectedErrorMessage);
    } finally {
      _isDeparting = false;
      notifyListeners();
    }
  }

  /// Mengambil hadiah. Tombol dinonaktifkan selama klaim berjalan (NFR-UX-01)
  /// dan ketukan berulang diabaikan (FR-EKS-05).
  Future<ActionResult> claim(String rewardId) async {
    if (_claimingIds.contains(rewardId)) {
      return ActionResult.failure(ExpeditionRules.busyMessage);
    }
    _claimingIds.add(rewardId);
    notifyListeners();
    try {
      return await _claimReward.execute(rewardId);
    } on Object catch (error, stackTrace) {
      developer.log('Gagal klaim', error: error, stackTrace: stackTrace);
      return ActionResult.failure(ExpeditionRules.unexpectedErrorMessage);
    } finally {
      _claimingIds.remove(rewardId);
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _expeditions.removeListener(notifyListeners);
    _pets.removeListener(notifyListeners);
    _clock.removeListener(notifyListeners);
    super.dispose();
  }
}