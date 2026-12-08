import 'package:flutter/foundation.dart';

abstract class InventoryRepository implements Listenable {
  Map<String, int> get items;

  int get totalCount;

  int countOf(String itemId);

  bool canAdd(int quantity);

  Future<void> add(String itemId, int quantity);

  Future<bool> remove(String itemId, [int quantity = 1]);

  getQuantity(String itemIdBola) {}

  Future<void> consumeItem(String itemId) async {}
}