import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/product.dart';
import '../providers/inventory_provider.dart';

const _reasons = ['Restock', 'Correction', 'Damaged/Lost'];

Future<void> showStockAdjustmentDialog(BuildContext context, {required Product product}) {
  return showDialog(context: context, builder: (_) => StockAdjustmentDialog(product: product));
}

class StockAdjustmentDialog extends StatefulWidget {
  const StockAdjustmentDialog({super.key, required this.product});

  final Product product;

  @override
  State<StockAdjustmentDialog> createState() => _StockAdjustmentDialogState();
}

class _StockAdjustmentDialogState extends State<StockAdjustmentDialog> {
  final _formKey = GlobalKey<FormState>();
  final _quantityController = TextEditingController();
  String _reason = _reasons.first;
  bool _isAddition = true;
  String? _error;

  @override
  void dispose() {
    _quantityController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final employee = context.read<AuthProvider>().employee;
    if (employee == null) return;

    final quantity = int.parse(_quantityController.text.trim());
    final ok = await context.read<InventoryProvider>().adjustStock(
          productId: widget.product.id,
          employeeId: employee.id,
          quantityChange: _isAddition ? quantity : -quantity,
          reason: _reason,
        );

    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
    } else {
      setState(() => _error = 'Failed to save adjustment');
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<InventoryProvider>();

    return AlertDialog(
      title: Text(widget.product.name),
      content: SizedBox(
        width: 340,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Current stock: ${widget.product.stockQuantity}'),
              const SizedBox(height: 16),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: true, label: Text('Add'), icon: Icon(Icons.add)),
                  ButtonSegment(value: false, label: Text('Remove'), icon: Icon(Icons.remove)),
                ],
                selected: {_isAddition},
                onSelectionChanged: (s) => setState(() => _isAddition = s.first),
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Quantity',
                controller: _quantityController,
                keyboardType: TextInputType.number,
                validator: (v) {
                  final n = int.tryParse((v ?? '').trim());
                  if (n == null || n <= 0) return 'Enter a quantity greater than 0';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _reason,
                decoration: const InputDecoration(labelText: 'Reason'),
                items: [for (final r in _reasons) DropdownMenuItem(value: r, child: Text(r))],
                onChanged: (v) => setState(() => _reason = v ?? _reasons.first),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        AppButton(label: 'Save', loading: provider.isSaving, onPressed: _submit),
      ],
    );
  }
}
