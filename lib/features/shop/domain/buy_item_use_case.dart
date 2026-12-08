import '../../../core/models/action_result.dart';
import '../../../core/models/item.dart';
import '../../pets/data/game_clock_repository.dart';
import '../../wallet/data/wallet_repository.dart';
import '../../wallet/domain/wallet_rules.dart';
import '../data/inventory_repository.dart';
import '../data/shop_repository.dart';
import 'shop_rules.dart';

class BuyItemUseCase {
  BuyItemUseCase({
    required ShopRepository shop,
    required WalletRepository wallet,
    required InventoryRepository inventory,
    required GameClockRepository clock,
  })  : _shop = shop,
        _wallet = wallet,
        _inventory = inventory,
        _clock = clock;

  final ShopRepository _shop;
  final WalletRepository _wallet;
  final InventoryRepository _inventory;
  final GameClockRepository _clock;

  Future<ActionResult> execute(Item item, int quantity) async {
    assert(quantity >= kMinBuyQuantity && quantity <= kMaxBuyQuantity);
    final total = item.price * quantity;

    if (item.id == kBolaId &&
        (quantity > 1 || _inventory.countOf(kBolaId) > 0)) {
      return const ActionResult.failure(kMsgBolaMax);
    }
    if (_wallet.balance < total) {
      return const ActionResult.failure(kMsgInsufficientCoins);
    }
    if (!_inventory.canAdd(quantity)) {
      return const ActionResult.failure(kMsgBagFull);
    }

    try {
      await _shop.purchase(item, quantity);
    } catch (_) {
      return const ActionResult.failure(kMsgShopBusy);
    }

    final recorded = await _wallet.record(
      hour: _clock.currentHour,
      amount: -total,
      description: 'Beli ${item.name} ×$quantity',
    );
    if (!recorded) {
      return const ActionResult.failure(kMsgInsufficientCoins);
    }
    await _inventory.add(item.id, quantity);
    return const ActionResult.success();
  }
}