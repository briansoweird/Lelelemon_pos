import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/cart_provider.dart';

class CartPanel extends StatefulWidget {
  const CartPanel({super.key});

  @override
  State<CartPanel> createState() => _CartPanelState();
}

class _CartPanelState extends State<CartPanel> {
  String _paymentMethod = 'cash';
  final _tenderedController = TextEditingController();

  @override
  void dispose() {
    _tenderedController.dispose();
    super.dispose();
  }

  double? get _tendered =>
      _tenderedController.text.trim().isEmpty ? null : double.tryParse(_tenderedController.text.trim());

  Future<void> _charge(CartProvider cart) async {
    final employee = context.read<AuthProvider>().employee;
    if (employee == null) return;

    // Blank tendered amount means "exact change" for speed at the register.
    final tendered = _paymentMethod == 'cash' ? (_tendered ?? cart.total) : null;
    if (tendered != null && tendered < cart.total) return;

    final success = await cart.checkout(
      employeeId: employee.id,
      paymentMethod: _paymentMethod,
      amountTendered: tendered,
    );

    if (!mounted) return;
    if (success) {
      _tenderedController.clear();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Sale complete')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final insufficientCash = _paymentMethod == 'cash' && _tendered != null && _tendered! < cart.total;
    final changeDue = _paymentMethod == 'cash' && _tendered != null ? _tendered! - cart.total : null;

    return Container(
      width: 340,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(left: BorderSide(color: Theme.of(context).dividerColor)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Current Sale', style: Theme.of(context).textTheme.titleMedium),
                if (!cart.isEmpty)
                  TextButton(onPressed: cart.clear, child: const Text('Clear')),
              ],
            ),
          ),
          Expanded(
            child: cart.isEmpty
                ? const Center(child: Text('Cart is empty'))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: cart.items.length,
                    itemBuilder: (context, index) {
                      final item = cart.items[index];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(item.product.name),
                        subtitle: Text(Formatters.currency(item.product.price)),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.remove_circle_outline),
                              onPressed: () => cart.updateQuantity(item.product.id, item.quantity - 1),
                            ),
                            Text('${item.quantity}'),
                            IconButton(
                              icon: const Icon(Icons.add_circle_outline),
                              onPressed: () => cart.updateQuantity(item.product.id, item.quantity + 1),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _SummaryRow(label: 'Subtotal', value: cart.subtotal),
                if (cart.discountType != DiscountType.none)
                  _SummaryRow(label: '${cart.discountType.label} Discount', value: -cart.discountAmount),
                _SummaryRow(label: 'Tax', value: cart.taxAmount),
                _SummaryRow(label: 'Total', value: cart.total, isTotal: true),
                const SizedBox(height: 12),
                DropdownButtonFormField<DiscountType>(
                  initialValue: cart.discountType,
                  decoration: const InputDecoration(labelText: 'Discount', isDense: true),
                  items: [
                    for (final type in DiscountType.values)
                      DropdownMenuItem(value: type, child: Text(type.label)),
                  ],
                  onChanged: (type) => cart.setDiscountType(type ?? DiscountType.none),
                ),
                const SizedBox(height: 12),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'cash', label: Text('Cash'), icon: Icon(Icons.money)),
                    ButtonSegment(value: 'card', label: Text('Card'), icon: Icon(Icons.credit_card)),
                    ButtonSegment(value: 'other', label: Text('Other'), icon: Icon(Icons.more_horiz)),
                  ],
                  selected: {_paymentMethod},
                  onSelectionChanged: (s) => setState(() => _paymentMethod = s.first),
                ),
                if (_paymentMethod == 'cash') ...[
                  const SizedBox(height: 8),
                  TextField(
                    controller: _tenderedController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Amount tendered (blank = exact)',
                      isDense: true,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  if (changeDue != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      insufficientCash
                          ? 'Insufficient amount'
                          : 'Change due: ${Formatters.currency(changeDue)}',
                      style: TextStyle(
                        color: insufficientCash
                            ? Theme.of(context).colorScheme.error
                            : Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ],
                ],
                if (cart.error != null) ...[
                  const SizedBox(height: 6),
                  Text(cart.error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ],
                const SizedBox(height: 12),
                AppButton(
                  label: 'Charge',
                  loading: cart.isCheckingOut,
                  onPressed: cart.isEmpty || insufficientCash ? null : () => _charge(cart),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value, this.isTotal = false});

  final String label;
  final double value;
  final bool isTotal;

  @override
  Widget build(BuildContext context) {
    final style = isTotal
        ? Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)
        : Theme.of(context).textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Text(Formatters.currency(value), style: style),
        ],
      ),
    );
  }
}
