import '../../../core/models/item.dart';

const int kInventoryCapacity = 10;
const int kMinBuyQuantity = 1;
const int kMaxBuyQuantity = 5;
const int kSellPercent = 50;
const String kBolaId = 'bola';

const Map<String, int> kInitialInventory = {'biskuit': 2};

const String kMsgBolaMax = 'Bola maksimal 1';
const String kMsgBagFull = 'Tas penuh';
const String kMsgShopBusy = 'Toko sedang sibuk, coba lagi';
const String kMsgOutOfStock = 'Barang habis';
const String kMsgUnknownItem = 'Barang tidak dikenal';

const List<Item> kKnownItems = [
  Item(id: 'biskuit', name: 'Biskuit', price: 10, type: ItemType.food),
  Item(id: 'ikan', name: 'Ikan Bakar', price: 25, type: ItemType.food),
  Item(id: 'obat', name: 'Obat', price: 40, type: ItemType.medicine),
  Item(id: 'vitamin', name: 'Vitamin', price: 35, type: ItemType.supplement),
  Item(id: kBolaId, name: 'Bola', price: 30, type: ItemType.toy),
];

Item? findKnownItem(String id) {
  for (final item in kKnownItems) {
    if (item.id == id) return item;
  }
  return null;
}
const String kMsgCatalogFailed = 'Toko tidak bisa dibuka, coba lagi';