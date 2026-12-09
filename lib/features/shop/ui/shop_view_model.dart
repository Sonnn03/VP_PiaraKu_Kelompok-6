import 'package:flutter/foundation.dart';

import '../../../core/models/item.dart';
import '../data/inventory_repository.dart';
import '../data/shop_repository.dart';
import '../domain/buy_item_use_case.dart';
import '../domain/sell_item_use_case.dart';
import '../domain/shop_rules.dart';

class InventoryLine {
  const InventoryLine({required this.item, required this.quantity});

  final Item item;
  final int quantity;
}

class ShopViewModel extends ChangeNotifier {
  ShopViewModel({
    required ShopRepository shop,
    required InventoryRepository inventory,
    required BuyItemUseCase buyItem,
    required SellItemUseCase sellItem,
  })  : _shop = shop,
        _inventory = inventory,
        _buyItem = buyItem,
        _sellItem = sellItem {
    _inventory.addListener(_onInventoryChanged);
  }

  final ShopRepository _shop;
  final InventoryRepository _inventory;
  final BuyItemUseCase _buyItem;
  final SellItemUseCase _sellItem;

  final Map<String, int> _quantities = {};
  List<Item> _catalog = const [];
  bool _hasRequestedCatalog = false;
  bool _isLoadingCatalog = false;
  String? _catalogError;
  bool _isBuying = false;
  String? _pendingMessage;

  List<Item> get catalog => _catalog;
  bool get isLoadingCatalog => _isLoadingCatalog;
  String? get catalogError => _catalogError;
  bool get isBuying => _isBuying;

  int get totalCount => _inventory.totalCount;
  int get capacity => kInventoryCapacity;
  int get minQuantity => kMinBuyQuantity;
  int get maxQuantity => kMaxBuyQuantity;

  List<InventoryLine> get inventoryLines {
    final lines = <InventoryLine>[];
    _inventory.items.forEach((id, quantity) {
      final item = findKnownItem(id);
      if (item != null && quantity > 0) {
        lines.add(InventoryLine(item: item, quantity: quantity));
      }
    });
    return lines;
  }

  int quantityOf(Item item) => _quantities[item.id] ?? kMinBuyQuantity;

  void setQuantity(Item item, int quantity) {
    _quantities[item.id] =
        quantity.clamp(kMinBuyQuantity, kMaxBuyQuantity).toInt();
    notifyListeners();
  }

  int sellPrice(Item item) => item.price * kSellPercent ~/ 100;

  String effectLabel(Item item) {
    return switch (item.type) {
      ItemType.food => 'Lapar −${item.hunger ?? 0}',
      ItemType.medicine => 'Obat, hanya saat Sakit',
      ItemType.supplement => 'Tambah energi, sekali sehari per peliharaan',
      ItemType.toy => 'Menambah kesenangan saat Main',
    };
  }

  Future<void> loadCatalogIfNeeded() async {
    if (_hasRequestedCatalog) return;
    await loadCatalog();
  }

  Future<void> loadCatalog() async {
    if (_isLoadingCatalog) return;
    _hasRequestedCatalog = true;
    _isLoadingCatalog = true;
    _catalogError = null;
    notifyListeners();
    try {
      _catalog = await _shop.fetchCatalog();
    } catch (_) {
      _catalogError = kMsgCatalogFailed;
    }
    _isLoadingCatalog = false;
    notifyListeners();
  }

  Future<void> buy(Item item) async {
    if (_isBuying) return;
    _isBuying = true;
    notifyListeners();
    try {
      final result = await _buyItem.execute(item, quantityOf(item));
      _pendingMessage = result.message;
    } catch (_) {
      _pendingMessage = kMsgShopBusy;
    }
    _isBuying = false;
    notifyListeners();
  }

  Future<void> sell(String itemId) async {
    final result = await _sellItem.execute(itemId);
    _pendingMessage = result.message;
    notifyListeners();
  }

  String? takeMessage() {
    final message = _pendingMessage;
    _pendingMessage = null;
    return message;
  }

  void _onInventoryChanged() => notifyListeners();

  @override
  void dispose() {
    _inventory.removeListener(_onInventoryChanged);
    super.dispose();
  }
}