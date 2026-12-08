import 'package:afl_3/core/models/action_result.dart';
import 'package:afl_3/features/expeditions/data/expedition_repository.dart';
import 'package:afl_3/features/expeditions/domain/expedition_rules.dart';
import 'package:afl_3/features/expeditions/domain/pending_reward.dart';
import 'package:afl_3/features/pets/data/game_clock_repository.dart';
import 'package:afl_3/features/shop/data/inventory_repository.dart';
import 'package:afl_3/features/wallet/data/wallet_repository.dart';

/// FR-EKS-05 — ambil hadiah ekspedisi.
///
/// Menyentuh ekspedisi (C), dompet dan inventori (B), serta jam (A), maka
/// logikanya di use-case (NFR-ARS-05).
class ClaimRewardUseCase {
  ClaimRewardUseCase({
    required ExpeditionRepository expeditions,
    required WalletRepository wallet,
    required InventoryRepository inventory,
    required GameClockRepository clock,
    required int Function(String itemId) sellValueOf,
  })  : _expeditions = expeditions,
        _wallet = wallet,
        _inventory = inventory,
        _clock = clock,
        _sellValueOf = sellValueOf;

  final ExpeditionRepository _expeditions;
  final WalletRepository _wallet;
  final InventoryRepository _inventory;
  final GameClockRepository _clock;

  /// 50% dari harga beli, dibulatkan ke bawah — aturan yang SAMA dengan
  /// FR-TKO-04 (jual), didefinisikan sekali oleh Modul B dan disuntik lewat
  /// constructor (NFR-ARS-03, NFR-ARS-10).
  final int Function(String itemId) _sellValueOf;

  // Hadiah yang sedang diklaim: klaim kedua untuk hadiah yang sama saat yang
  // pertama belum selesai ditolak (FR-EKS-05, TC-19).
  final Set<String> _inFlight = {};

  Future<ActionResult> execute(String rewardId) async {
    if (!_inFlight.add(rewardId)) {
      return ActionResult.failure(ExpeditionRules.busyMessage);
    }
    try {
      PendingReward? reward;
      for (final r in _expeditions.pendingRewards) {
        if (r.id == rewardId) reward = r;
      }
      if (reward == null) {
        return ActionResult.failure(ExpeditionRules.rewardNotFoundMessage);
      }

      // (1) Server. Gagal -> hadiah tetap tertunda, tidak ada yang berubah.
      final RewardResult result;
      try {
        result = await _expeditions.fetchReward(reward.destinationId);
      } on Object {
        return ActionResult.failure(ExpeditionRules.claimFailedMessage);
      }

      final hour = _clock.currentHour;

      // (2) Koin ekspedisi.
      await _wallet.addTransaction(
        hour: hour,
        amount: result.coins,
        description: ExpeditionRules.rewardDescription(reward.destinationName),
      );

      // (3) Barang: masuk inventori, atau diganti koin bila tas penuh.
      var message = 'Hadiah diambil: +${result.coins} koin';
      final itemId = result.itemId;
      if (itemId != null) {
        final itemName = ExpeditionRules.itemName(itemId);
        if (_inventory.hasSpaceFor(1)) {
          await _inventory.addItem(itemId, 1);
          message += ', +1 $itemName';
        } else {
          final replacement = _sellValueOf(itemId);
          await _wallet.addTransaction(
            hour: hour,
            amount: replacement,
            description: ExpeditionRules.fullInventoryDescription,
          );
          message += ', tas penuh ($itemName diganti +$replacement koin)';
        }
      }

      // (4) Hadiah dihapus dan hitungan klaim naik. Dilakukan terakhir supaya
      // transaksi hadiah tercatat lebih dulu daripada "Pencapaian: Penjelajah".
      await _expeditions.completeClaim(reward.id);
      return ActionResult.success(message);
    } finally {
      _inFlight.remove(rewardId);
    }
  }
}