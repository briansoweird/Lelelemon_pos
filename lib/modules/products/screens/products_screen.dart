import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/loading_indicator.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/product_provider.dart';
import '../widgets/product_card.dart';
import '../widgets/product_form_dialog.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<ProductProvider>().load());
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductProvider>();
    final isAdmin = context.watch<AuthProvider>().employee?.isAdmin ?? false;

    return Scaffold(
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              onPressed: () => showProductFormDialog(context),
              icon: const Icon(Icons.add),
              label: const Text('Add Product'),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: const InputDecoration(
                      hintText: 'Search products...',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: provider.setSearchQuery,
                  ),
                ),
                const SizedBox(width: 12),
                DropdownButton<String?>(
                  value: provider.categoryFilter,
                  hint: const Text('All categories'),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('All categories')),
                    for (final c in provider.categories) DropdownMenuItem(value: c.id, child: Text(c.name)),
                  ],
                  onChanged: provider.setCategoryFilter,
                ),
              ],
            ),
          ),
          Expanded(
            child: provider.isLoading
                ? const LoadingIndicator()
                : provider.error != null
                    ? ErrorRetry(message: provider.error!, onRetry: provider.load)
                    : provider.products.isEmpty
                        ? const Center(child: Text('No products yet.'))
                        : GridView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 220,
                              mainAxisSpacing: 12,
                              crossAxisSpacing: 12,
                              childAspectRatio: 0.78,
                            ),
                            itemCount: provider.products.length,
                            itemBuilder: (context, index) {
                              final product = provider.products[index];
                              return ProductCard(
                                product: product,
                                onTap: isAdmin ? () => showProductFormDialog(context, product: product) : null,
                                trailing: isAdmin
                                    ? PopupMenuButton<String>(
                                        onSelected: (value) {
                                          if (value == 'toggle') {
                                            provider.setActive(product.id, !product.isActive);
                                          } else if (value == 'delete') {
                                            provider.deleteProduct(product.id);
                                          }
                                        },
                                        itemBuilder: (context) => [
                                          PopupMenuItem(
                                            value: 'toggle',
                                            child: Text(product.isActive ? 'Deactivate' : 'Activate'),
                                          ),
                                          const PopupMenuItem(value: 'delete', child: Text('Delete')),
                                        ],
                                      )
                                    : null,
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}
