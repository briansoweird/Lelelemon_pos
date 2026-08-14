import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../models/sales_summary.dart';

class ReportsRepository {
  SupabaseClient get _client => SupabaseConfig.client;

  /// Fetches completed orders (and their line items) between [from] and [to]
  /// inclusive, then aggregates totals, top products, and a daily series
  /// client-side. Fine at POS scale; move to a SQL RPC if volume grows.
  Future<SalesSummary> getSummary({required DateTime from, required DateTime to}) async {
    final orders = await _client
        .from('orders')
        .select('id, total, created_at')
        .eq('status', 'completed')
        .gte('created_at', from.toUtc().toIso8601String())
        .lte('created_at', to.toUtc().toIso8601String());

    if (orders.isEmpty) return SalesSummary.empty;

    final orderIds = orders.map((o) => o['id'] as String).toList();
    final items = await _client.from('order_items').select('product_name, quantity, subtotal').inFilter(
      'order_id',
      orderIds,
    );

    final totalSales = orders.fold<double>(0, (sum, o) => sum + (o['total'] as num).toDouble());

    final byDay = <String, double>{};
    for (final order in orders) {
      final createdAt = DateTime.parse(order['created_at'] as String).toLocal();
      final key = '${createdAt.year}-${createdAt.month}-${createdAt.day}';
      byDay[key] = (byDay[key] ?? 0) + (order['total'] as num).toDouble();
    }
    final dailyTotals = byDay.entries.map((e) {
      final parts = e.key.split('-').map(int.parse).toList();
      return DailySales(day: DateTime(parts[0], parts[1], parts[2]), total: e.value);
    }).toList()
      ..sort((a, b) => a.day.compareTo(b.day));

    final byProduct = <String, ({int quantity, double revenue})>{};
    for (final item in items) {
      final name = item['product_name'] as String;
      final existing = byProduct[name];
      final quantity = item['quantity'] as int;
      final subtotal = (item['subtotal'] as num).toDouble();
      byProduct[name] = (
        quantity: (existing?.quantity ?? 0) + quantity,
        revenue: (existing?.revenue ?? 0) + subtotal,
      );
    }
    final topProducts = byProduct.entries
        .map((e) => ProductSales(productName: e.key, quantitySold: e.value.quantity, revenue: e.value.revenue))
        .toList()
      ..sort((a, b) => b.revenue.compareTo(a.revenue));

    return SalesSummary(
      totalSales: totalSales,
      orderCount: orders.length,
      topProducts: topProducts.take(10).toList(),
      dailyTotals: dailyTotals,
    );
  }

  /// Individual completed sales in the range, newest first, for the history list.
  Future<List<OrderHistoryEntry>> fetchOrderHistory({required DateTime from, required DateTime to}) async {
    final rows = await _client
        .from('orders')
        .select('id, order_number, total, payment_method, created_at, employees(full_name)')
        .eq('status', 'completed')
        .gte('created_at', from.toUtc().toIso8601String())
        .lte('created_at', to.toUtc().toIso8601String())
        .order('created_at', ascending: false);

    return rows.map(OrderHistoryEntry.fromMap).toList();
  }
}
