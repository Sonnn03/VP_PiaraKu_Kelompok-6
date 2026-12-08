import '../../../core/models/action_result.dart';
import '../../pets/data/game_clock_repository.dart';
import '../../wallet/data/wallet_repository.dart';
import '../data/inventory_repository.dart';
import 'shop_rules.dart';

class SellItemUseCase {
  SellItemUseCase({
    required WalletRepository wallet,
    required InventoryRepository inventory,
    required GameClockRepository clock,
  })  : _wallet = wallet,
        _inventory = inventory,
        _clock = clock;

  final WalletRepository _wallet;
  final InventoryRepository _inventory;
  final GameClockRepository _clock;

  Future<ActionResult> execute(String itemId) async {
    final item = findKnownItem(itemId);
    if (item == null) return const ActionResult.failure(kMsgUnknownItem);

    final removed = await _inventory.remove(itemId);
    if (!removed) return const ActionResult.failure(kMsgOutOfStock);

    final price = item.price * kSellPercent ~/ 100;
    await _wallet.record(
      hour: _clock.currentHour,
      amount: price,
      description: 'Jual ${item.name}',
    );
    return const ActionResult.success();
  }
}