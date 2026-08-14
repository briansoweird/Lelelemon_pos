import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../models/cart_item.dart';

class OrderRepository {
  SupabaseClient get _client => SupabaseConfig.client;

  Future<void> createOrder({
    required String employeeId,
    required List<CartItem> items,
    required double subtotal,
    double discountAmount = 0,
    required double taxAmount,
    required double total,
    required String paymentMethod,
    double? amountTendered,
    double? changeDue,
    String? notes,
  }) async {
    final order = await _client
        .from('orders')
        .insert({
          'employee_id': employeeId,
          'subtotal': subtotal,
          'discount_amount': discountAmount,
          'tax_amount': taxAmount,
          'total': total,
          'payment_method': paymentMethod,
          'amount_tendered': amountTendered,
          'change_due': changeDue,
          'notes': notes,
        })
        .select()
        .single();

    await _client.from('order_items').insert([
      for (final item in items)
        {
          'order_id': order['id'],
          'product_id': item.product.id,
          'product_name': item.product.name,
          'unit_price': item.product.price,
          'quantity': item.quantity,
          'subtotal': item.subtotal,
        },
    ]);
  }
}
