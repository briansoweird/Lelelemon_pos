import 'package:flutter/material.dart';

import '../../../core/utils/formatters.dart';
import '../models/sales_summary.dart';

Future<void> showDayHistoryDialog(
  BuildContext context, {
  required DateTime day,
  required List<OrderHistoryEntry> orders,
}) {
  return showDialog(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(Formatters.day(day)),
      content: SizedBox(
        width: 380,
        child: orders.isEmpty
            ? const Text('No sales that day.')
            : SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final order in orders)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(order.orderNumber),
                        subtitle: Text(
                          '${Formatters.dateTime(order.createdAt)} · ${order.employeeName} · ${order.paymentMethod}',
                        ),
                        trailing: Text(Formatters.currency(order.total)),
                      ),
                  ],
                ),
              ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Close')),
      ],
    ),
  );
}
