class Product {
  const Product({
    required this.id,
    required this.name,
    this.description,
    this.categoryId,
    this.sku,
    this.barcode,
    required this.price,
    this.cost,
    this.imageUrl,
    required this.stockQuantity,
    required this.trackInventory,
    required this.isActive,
  });

  final String id;
  final String name;
  final String? description;
  final String? categoryId;
  final String? sku;
  final String? barcode;
  final double price;
  final double? cost;
  final String? imageUrl;
  final int stockQuantity;
  final bool trackInventory;
  final bool isActive;

  bool get isOutOfStock => trackInventory && stockQuantity <= 0;

  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'] as String,
      name: map['name'] as String,
      description: map['description'] as String?,
      categoryId: map['category_id'] as String?,
      sku: map['sku'] as String?,
      barcode: map['barcode'] as String?,
      price: (map['price'] as num).toDouble(),
      cost: (map['cost'] as num?)?.toDouble(),
      imageUrl: map['image_url'] as String?,
      stockQuantity: map['stock_quantity'] as int? ?? 0,
      trackInventory: map['track_inventory'] as bool? ?? true,
      isActive: map['is_active'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toInsertMap() {
    return {
      'name': name,
      'description': description,
      'category_id': categoryId,
      'sku': sku,
      'barcode': barcode,
      'price': price,
      'cost': cost,
      'image_url': imageUrl,
      'stock_quantity': stockQuantity,
      'track_inventory': trackInventory,
      'is_active': isActive,
    };
  }
}
