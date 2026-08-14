class ProductSales {
  const ProductSales({required this.productName, required this.quantitySold, required this.revenue});

  final String productName;
  final int quantitySold;
  final double revenue;
}

class DailySales {
  const DailySales({required this.day, required this.total});

  final DateTime day;
  final double total;
}

class OrderHistoryEntry {
  const OrderHistoryEntry({
    required this.id,
    required this.orderNumber,
    required this.total,
    required this.paymentMethod,
    required this.employeeName,
    required this.createdAt,
  });

  final String id;
  final String orderNumber;
  final double total;
  final String paymentMethod;
  final String employeeName;
  final DateTime createdAt;

  factory OrderHistoryEntry.fromMap(Map<String, dynamic> map) {
    final employee = map['employees'] as Map<String, dynamic>?;
    return OrderHistoryEntry(
      id: map['id'] as String,
      orderNumber: map['order_number'] as String,
      total: (map['total'] as num).toDouble(),
      paymentMethod: map['payment_method'] as String,
      employeeName: employee?['full_name'] as String? ?? 'Unknown',
      createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
    );
  }
}

class SalesSummary {
  const SalesSummary({
    required this.totalSales,
    required this.orderCount,
    required this.topProducts,
    required this.dailyTotals,
  });

  final double totalSales;
  final int orderCount;
  final List<ProductSales> topProducts;
  final List<DailySales> dailyTotals;

  double get averageOrder => orderCount == 0 ? 0 : totalSales / orderCount;

  static const empty = SalesSummary(totalSales: 0, orderCount: 0, topProducts: [], dailyTotals: []);
}
