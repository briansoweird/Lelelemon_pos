import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../models/product.dart';
import '../providers/inventory_provider.dart';
import '../widgets/stock_adjustment_dialog.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<InventoryProvider>().load());
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: const TabBar(tabs: [Tab(text: 'Stock Levels'), Tab(text: 'History')]),
        body: const TabBarView(children: [_StockTab(), _HistoryTab()]),
      ),
    );
  }
}

class _StockTab extends StatelessWidget {
  const _StockTab();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<InventoryProvider>();

    if (provider.isLoading) return const LoadingIndicator();
    if (provider.error != null) return ErrorRetry(message: provider.error!, onRetry: provider.load);
    if (provider.products.isEmpty) return const Center(child: Text('No tracked products yet.'));

    return RefreshIndicator(
      onRefresh: provider.load,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: provider.products.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final product = provider.products[index];
          return Card(
            child: ListTile(
              title: Text(product.name),
              subtitle: Text(_stockLabel(product)),
              subtitleTextStyle: TextStyle(color: _stockColor(product)),
              trailing: OutlinedButton(
                onPressed: () => showStockAdjustmentDialog(context, product: product),
                child: const Text('Adjust'),
              ),
            ),
          );
        },
      ),
    );
  }

  String _stockLabel(Product product) {
    if (product.stockQuantity <= 0) return 'Out of stock';
    if (product.stockQuantity <= AppConstants.lowStockThreshold) return 'Low stock · ${product.stockQuantity} left';
    return '${product.stockQuantity} in stock';
  }

  Color _stockColor(Product product) {
    if (product.stockQuantity <= 0) return AppColors.error;
    if (product.stockQuantity <= AppConstants.lowStockThreshold) return AppColors.primaryDark;
    return AppColors.textSecondary;
  }
}

class _HistoryTab extends StatelessWidget {
  const _HistoryTab();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<InventoryProvider>();

    if (provider.isLoading) return const LoadingIndicator();
    if (provider.error != null) return ErrorRetry(message: provider.error!, onRetry: provider.load);
    if (provider.adjustments.isEmpty) return const Center(child: Text('No stock adjustments yet.'));

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: provider.adjustments.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final adjustment = provider.adjustments[index];
        final isPositive = adjustment.quantityChange > 0;
        return Card(
          child: ListTile(
            title: Text(adjustment.productName),
            subtitle: Text(
              '${Formatters.dateTime(adjustment.createdAt)} · ${adjustment.employeeName} · ${adjustment.reason}',
            ),
            trailing: Text(
              '${isPositive ? '+' : ''}${adjustment.quantityChange}',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: isPositive ? AppColors.success : AppColors.error,
              ),
            ),
          ),
        );
      },
    );
  }
}
