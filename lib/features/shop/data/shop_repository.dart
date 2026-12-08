import '../../../core/models/item.dart';
import 'shop_repository.dart';
import 'shop_service.dart';

class ShopRepositoryImpl implements ShopRepository {
  ShopRepositoryImpl(this._service);

  final ShopService _service;

  @override
  Future<List<Item>> fetchCatalog() async {
    final raw = await _service.fetchCatalog();
    return raw.map(Item.fromMap).toList(growable: false);
  }

  @override
  Future<void> purchase(Item item, int quantity) {
    return _service.purchase(item.id, quantity);
  }
}