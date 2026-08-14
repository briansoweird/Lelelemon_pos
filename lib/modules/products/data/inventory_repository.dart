import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../models/inventory_adjustment.dart';

class InventoryRepository {
  SupabaseClient get _client => SupabaseConfig.client;

  Future<List<InventoryAdjustment>> fetchRecentAdjustments({int limit = 50}) async {
    final rows = await _client
        .from('inventory_adjustments')
        .select('id, quantity_change, reason, created_at, products(name), employees(full_name)')
        .order('created_at', ascending: false)
        .limit(limit);
    return rows.map(InventoryAdjustment.fromMap).toList();
  }

  Future<void> createAdjustment({
    required String productId,
    required String employeeId,
    required int quantityChange,
    required String reason,
  }) async {
    await _client.from('inventory_adjustments').insert({
      'product_id': productId,
      'employee_id': employeeId,
      'quantity_change': quantityChange,
      'reason': reason,
    });
  }
}
