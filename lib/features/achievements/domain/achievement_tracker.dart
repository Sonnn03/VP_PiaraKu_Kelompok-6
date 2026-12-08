import 'dart:async';
import 'dart:developer' as developer;

import 'package:afl_3/core/models/pet.dart';
import 'package:afl_3/features/achievements/data/achievement_repository.dart';
import 'package:afl_3/features/achievements/domain/achievement.dart';
import 'package:afl_3/features/achievements/domain/achievement_rules.dart';
import 'package:afl_3/features/expeditions/data/expedition_repository.dart';
import 'package:afl_3/features/pets/data/game_clock_repository.dart';
import 'package:afl_3/features/pets/data/pet_repository.dart';
import 'package:afl_3/features/wallet/data/wallet_repository.dart';

class AchievementTracker {
  AchievementTracker({
    required AchievementRepository achievements,
    required PetRepository pets,
    required WalletRepository wallet,
    required GameClockRepository clock,
    required ExpeditionRepository expeditions,
  })  : _achievements = achievements,
        _pets = pets,
        _wallet = wallet,
        _clock = clock,
        _expeditions = expeditions {
    _pets.addListener(_onSourceChanged);
    _wallet.addListener(_onSourceChanged);
    _expeditions.addListener(_onSourceChanged);
  }

  final AchievementRepository _achievements;
  final PetRepository _pets;
  final WalletRepository _wallet;
  final GameClockRepository _clock;
  final ExpeditionRepository _expeditions;

  Completer<void>? _running;
  bool _dirty = false;

  void dispose() {
    _pets.removeListener(_onSourceChanged);
    _wallet.removeListener(_onSourceChanged);
    _expeditions.removeListener(_onSourceChanged);
  }

  void _onSourceChanged() {
    evaluate().catchError((Object error, StackTrace stackTrace) {
      developer.log(
        'Evaluasi pencapaian gagal',
        error: error,
        stackTrace: stackTrace,
      );
    });
  }

  /// Dipanggil Modul A SETELAH Feed berhasil dan state pet sudah diperbarui
  /// (item terpakai, statistik berubah, CP naik).
  ///
  /// * Sahabat Pertama: Feed berhasil yang pertama.
  /// * Dokter Hewan: Obat yang diterima (hanya mungkin saat pet Sakit,
  ///   FR-PET-05) dan pet itu kini tidak Sakit lagi.
  Future<void> onPetFed({required String petId, required String itemId, required Pet pet, required bool wasSick}) async {
    await _unlock(AchievementId.sahabatPertama);

    if (itemId == AchievementRules.medicineItemId) {
      final matchingPets = _pets.pets.where((pet) => pet.id == petId);
      if (matchingPets.isNotEmpty &&
          matchingPets.first.status != PetStatus.sakit) {
        await _unlock(AchievementId.dokterHewan);
      }
    }
    await evaluate();
  }

  /// Mengecek semua pencapaian berbasis keadaan. Aman dipanggil berulang dan
  /// bersamaan: pemanggilan yang tiba saat evaluasi berjalan hanya menandai
  /// "ulangi sekali lagi" lalu menunggu putaran yang sama.
  Future<void> evaluate() {
    final running = _running;
    if (running != null) {
      _dirty = true;
      return running.future;
    }
    final completer = Completer<void>();
    _running = completer;
    _runLoop(completer);
    return completer.future;
  }

  Future<void> _runLoop(Completer<void> completer) async {
    try {
      do {
        _dirty = false;
        await _evaluateOnce();
      } while (_dirty);
      // Tidak ada `await` antara pengecekan _dirty di atas dan baris ini,
      // jadi tidak ada panggilan evaluate() yang bisa "terselip" dan hilang.
      _running = null;
      completer.complete();
    } on Object catch (error, stackTrace) {
      _running = null;
      completer.completeError(error, stackTrace);
    }
  }

  Future<void> _evaluateOnce() async {
    if (_familyComplete()) await _unlock(AchievementId.keluargaBesar);
    if (_anyAdult()) await _unlock(AchievementId.tumbuhDewasa);
    if (_expeditions.claimedRewardCount >=
        AchievementRules.claimedRewardsForExplorer) {
      await _unlock(AchievementId.penjelajah);
    }
    if (_wallet.balance >= AchievementRules.juraganBalance) {
      await _unlock(AchievementId.juragan);
    }
  }

  bool _familyComplete() => _pets.pets.length >= AchievementRules.familySize;

  bool _anyAdult() => _pets.pets.any((p) => p.stage == PetStage.dewasa);

  /// Membuka pencapaian (sekali saja) lalu mencatat hadiahnya sebagai
  /// transaksi "Pencapaian: <nama>" (FR-PCP-01).
  Future<void> _unlock(AchievementId id) async {
    if (_achievements.isUnlocked(id)) return;
    final hour = _clock.currentHour;
    final newlyUnlocked = await _achievements.unlock(id, hour);
    if (!newlyUnlocked) return;
    final definition = AchievementRules.definitionOf(id);
    await _wallet.record(
      hour: hour,
      amount: definition.reward,
      description: AchievementRules.rewardDescription(definition.name),
    );
  }

  Future<void> onPetPlayed({required Pet pet}) async {}

  Future<void> onPetAdopted({required int totalPets}) async {}

  Future<void> onTimeAdvanced(int newHour) async {}
}