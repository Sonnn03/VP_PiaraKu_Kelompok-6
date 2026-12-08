import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../core/services/storage_service.dart';
import '../domain/shop_rules.dart';
import 'inventory_repository.dart';

class InventoryRepositoryImpl extends ChangeNotifier
    implements InventoryRepository {
  InventoryRepositoryImpl(this._storage);

  static const String _storageKey = 'inventory_items';

  final StorageService _storage;
  Map<String, int> _items = Map.of(kInitialInventory);

  Future<void> load() async {
    final raw = _storage.read(_storageKey);
    if (raw is! String) return;
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    _items = decoded.map((key, value) => MapEntry(key, value as int));
    notifyListeners();
  }

  @override
  Map<String, int> get items => Map.unmodifiable(_items);

  @override
  int get totalCount => _items.values.fold<int>(0, (sum, qty) => sum + qty);

  @override
  int countOf(String itemId) => _items[itemId] ?? 0;

  @override
  int getQuantity(String itemId) => countOf(itemId);

  @override
  bool canAdd(int quantity) => totalCount + quantity <= kInventoryCapacity;

  @override
  Future<void> add(String itemId, int quantity) async {
    _items = {..._items, itemId: countOf(itemId) + quantity};
    notifyListeners();
    await _save();
  }

  @override
  Future<bool> remove(String itemId, [int quantity = 1]) async {
    final current = countOf(itemId);
    if (current < quantity) return false;
    final updated = Map<String, int>.of(_items);
    if (current - quantity == 0) {
      updated.remove(itemId);
    } else {
      updated[itemId] = current - quantity;
    }
    _items = updated;
    notifyListeners();
    await _save();
    return true;
  }

  @override
  Future<bool> consumeItem(String itemId, [int quantity = 1]) =>
      remove(itemId, quantity);

  Future<void> _save() => _storage.write(_storageKey, jsonEncode(_items));
}