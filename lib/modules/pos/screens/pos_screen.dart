import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../products/providers/product_provider.dart';
import '../../products/widgets/product_card.dart';
import '../providers/cart_provider.dart';
import '../widgets/cart_panel.dart';

class PosScreen extends StatefulWidget {
  const PosScreen({super.key});

  @override
  State<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends State<PosScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<ProductProvider>().load());
  }

  @override
  Widget build(BuildContext context) {
    final products = context.watch<ProductProvider>();
    final cart = context.watch<CartProvider>();
    final isWide = MediaQuery.of(context).size.width >= AppConstants.tabletBreakpoint;

    final grid = Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            decoration: const InputDecoration(hintText: 'Search products...', prefixIcon: Icon(Icons.search)),
            onChanged: products.setSearchQuery,
          ),
        ),
        Expanded(
          child: products.isLoading
              ? const LoadingIndicator()
              : products.error != null
                  ? ErrorRetry(message: products.error!, onRetry: products.load)
                  : GridView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: 200,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 0.85,
                      ),
                      itemCount: products.activeProductsForSale.length,
                      itemBuilder: (context, index) {
                        final product = products.activeProductsForSale[index];
                        return ProductCard(
                          product: product,
                          onTap: product.isOutOfStock ? null : () => cart.addProduct(product),
                        );
                      },
                    ),
        ),
      ],
    );

    if (isWide) {
      return Row(
        children: [
          Expanded(child: grid),
          const CartPanel(),
        ],
      );
    }

    return Stack(
      children: [
        grid,
        Positioned(
          right: 16,
          bottom: 16,
          child: FloatingActionButton.extended(
            onPressed: () => showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              builder: (_) => const SizedBox(height: 500, child: CartPanel()),
            ),
            icon: const Icon(Icons.shopping_cart),
            label: Text('${cart.items.length}'),
          ),
        ),
      ],
    );
  }
}
