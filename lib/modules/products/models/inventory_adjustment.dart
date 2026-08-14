class InventoryAdjustment {
  const InventoryAdjustment({
    required this.id,
    required this.productName,
    required this.employeeName,
    required this.quantityChange,
    required this.reason,
    required this.createdAt,
  });

  final String id;
  final String productName;
  final String employeeName;
  final int quantityChange;
  final String reason;
  final DateTime createdAt;

  factory InventoryAdjustment.fromMap(Map<String, dynamic> map) {
    final product = map['products'] as Map<String, dynamic>?;
    final employee = map['employees'] as Map<String, dynamic>?;
    return InventoryAdjustment(
      id: map['id'] as String,
      productName: product?['name'] as String? ?? 'Unknown product',
      employeeName: employee?['full_name'] as String? ?? 'Unknown',
      quantityChange: map['quantity_change'] as int,
      reason: map['reason'] as String,
      createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
    );
  }
}
