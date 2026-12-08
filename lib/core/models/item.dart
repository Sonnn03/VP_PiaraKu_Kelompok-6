enum ItemType { food, medicine, supplement, toy }

class Item {
  const Item({
    required this.id,
    required this.name,
    required this.price,
    required this.type,
    this.hunger,
  });

  final String id;
  final String name;
  final int price;
  final ItemType type;
  final int? hunger;

  factory Item.fromMap(Map<String, dynamic> map) => Item(
        id: map['id'] as String,
        name: map['name'] as String,
        price: map['price'] as int,
        type: ItemType.values.byName(map['type'] as String),
        hunger: map['hunger'] as int?,
      );

  Item copyWith({
    String? id,
    String? name,
    int? price,
    ItemType? type,
    int? hunger,
  }) =>
      Item(
        id: id ?? this.id,
        name: name ?? this.name,
        price: price ?? this.price,
        type: type ?? this.type,
        hunger: hunger ?? this.hunger,
      );
}