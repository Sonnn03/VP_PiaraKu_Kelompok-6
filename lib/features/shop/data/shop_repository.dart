import '../../../core/models/item.dart';

abstract class ShopRepository {
  Future<List<Item>> fetchCatalog();

  Future<void> purchase(Item item, int quantity);
}