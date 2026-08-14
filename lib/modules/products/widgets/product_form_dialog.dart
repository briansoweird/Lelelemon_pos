import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../data/product_repository.dart';
import '../models/product.dart';
import '../providers/product_provider.dart';

/// Shows the add/edit product dialog. Pass an existing [product] to edit it.
Future<void> showProductFormDialog(BuildContext context, {Product? product}) {
  return showDialog(
    context: context,
    builder: (_) => ProductFormDialog(product: product),
  );
}

class ProductFormDialog extends StatefulWidget {
  const ProductFormDialog({super.key, this.product});

  final Product? product;

  @override
  State<ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends State<ProductFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _priceController;
  late final TextEditingController _costController;
  late final TextEditingController _skuController;
  late final TextEditingController _stockController;

  String? _categoryId;
  bool _trackInventory = true;
  bool _isActive = true;
  bool _saving = false;
  String? _error;

  Uint8List? _pickedImageBytes;
  String? _pickedImageExt;

  bool get _isEditing => widget.product != null;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _nameController = TextEditingController(text: p?.name ?? '');
    _descriptionController = TextEditingController(text: p?.description ?? '');
    _priceController = TextEditingController(text: p != null ? p.price.toString() : '');
    _costController = TextEditingController(text: p?.cost?.toString() ?? '');
    _skuController = TextEditingController(text: p?.sku ?? '');
    _stockController = TextEditingController(text: (p?.stockQuantity ?? 0).toString());
    _categoryId = p?.categoryId;
    _trackInventory = p?.trackInventory ?? true;
    _isActive = p?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _costController.dispose();
    _skuController.dispose();
    _stockController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 800);
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    setState(() {
      _pickedImageBytes = bytes;
      _pickedImageExt = picked.name.split('.').last;
    });
  }

  Future<void> _addCategory() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New Category'),
        content: AppTextField(label: 'Name', controller: controller),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: const Text('Add')),
        ],
      ),
    );
    if (name == null || name.isEmpty || !mounted) return;
    final category = await context.read<ProductProvider>().createCategory(name);
    setState(() => _categoryId = category.id);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    final provider = context.read<ProductProvider>();
    final product = Product(
      id: widget.product?.id ?? '',
      name: _nameController.text.trim(),
      description: _descriptionController.text.trim().isEmpty ? null : _descriptionController.text.trim(),
      categoryId: _categoryId,
      sku: _skuController.text.trim().isEmpty ? null : _skuController.text.trim(),
      barcode: widget.product?.barcode,
      price: double.parse(_priceController.text.trim()),
      cost: _costController.text.trim().isEmpty ? null : double.tryParse(_costController.text.trim()),
      imageUrl: widget.product?.imageUrl,
      stockQuantity: int.tryParse(_stockController.text.trim()) ?? 0,
      trackInventory: _trackInventory,
      isActive: _isActive,
    );

    try {
      if (_isEditing) {
        var updated = product;
        if (_pickedImageBytes != null) {
          final url = await ProductRepository().uploadPhoto(
            productId: widget.product!.id,
            bytes: _pickedImageBytes!,
            fileExt: _pickedImageExt ?? 'jpg',
          );
          updated = Product(
            id: product.id,
            name: product.name,
            description: product.description,
            categoryId: product.categoryId,
            sku: product.sku,
            barcode: product.barcode,
            price: product.price,
            cost: product.cost,
            imageUrl: url,
            stockQuantity: product.stockQuantity,
            trackInventory: product.trackInventory,
            isActive: product.isActive,
          );
        }
        await provider.updateProduct(widget.product!.id, updated);
      } else {
        await provider.createProduct(product);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      setState(() => _error = 'Failed to save product');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = context.watch<ProductProvider>().categories;

    return AlertDialog(
      title: Text(_isEditing ? 'Edit Product' : 'New Product'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                GestureDetector(
                  onTap: _pickImage,
                  child: Container(
                    height: 120,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _pickedImageBytes != null
                        ? Image.memory(_pickedImageBytes!, fit: BoxFit.cover)
                        : (widget.product?.imageUrl != null
                            ? Image.network(widget.product!.imageUrl!, fit: BoxFit.cover)
                            : const Center(child: Icon(Icons.add_a_photo_outlined))),
                  ),
                ),
                const SizedBox(height: 16),
                AppTextField(
                  label: 'Name',
                  controller: _nameController,
                  validator: (v) => Validators.required(v, field: 'Name'),
                ),
                const SizedBox(height: 12),
                AppTextField(label: 'Description', controller: _descriptionController),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: AppTextField(
                        label: 'Price',
                        controller: _priceController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        validator: Validators.price,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AppTextField(
                        label: 'Cost (optional)',
                        controller: _costController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: AppTextField(label: 'SKU (optional)', controller: _skuController)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AppTextField(
                        label: 'Stock Qty',
                        controller: _stockController,
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String?>(
                        initialValue: _categoryId,
                        decoration: const InputDecoration(labelText: 'Category'),
                        items: [
                          const DropdownMenuItem(value: null, child: Text('None')),
                          for (final c in categories) DropdownMenuItem(value: c.id, child: Text(c.name)),
                        ],
                        onChanged: (v) => setState(() => _categoryId = v),
                      ),
                    ),
                    IconButton(onPressed: _addCategory, icon: const Icon(Icons.add)),
                  ],
                ),
                SwitchListTile(
                  title: const Text('Track inventory'),
                  value: _trackInventory,
                  onChanged: (v) => setState(() => _trackInventory = v),
                ),
                SwitchListTile(
                  title: const Text('Active (visible in POS)'),
                  value: _isActive,
                  onChanged: (v) => setState(() => _isActive = v),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        AppButton(label: 'Save', loading: _saving, onPressed: _submit),
      ],
    );
  }
}
