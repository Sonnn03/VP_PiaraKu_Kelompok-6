import '../../../core/models/item.dart';
import 'shop_repository.dart';
import 'shop_service.dart';

class ShopRepositoryImpl implements ShopRepository {
  ShopRepositoryImpl(this._service);

  final ShopService _service;

  @override
  Future<List<Item>> fetchCatalog() async {
    final data = await _service.fetchCatalog();

    return data.map((item) => Item.fromMap(item)).toList();
  }

  @override
  Future<void> purchase(Item item, int quantity) {
    return _service.purchase(item.id, quantity);
  }
}