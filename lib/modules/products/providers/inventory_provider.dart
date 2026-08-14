import 'package:flutter/foundation.dart';

import '../data/inventory_repository.dart';
import '../data/product_repository.dart';
import '../models/inventory_adjustment.dart';
import '../models/product.dart';

class InventoryProvider extends ChangeNotifier {
  InventoryProvider({InventoryRepository? repository, ProductRepository? productRepository})
      : _repository = repository ?? InventoryRepository(),
        _productRepository = productRepository ?? ProductRepository();

  final InventoryRepository _repository;
  final ProductRepository _productRepository;

  List<Product> products = [];
  List<InventoryAdjustment> adjustments = [];
  bool isLoading = false;
  bool isSaving = false;
  String? error;

  Future<void> load() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      final results = await Future.wait([
        _productRepository.fetchProducts(),
        _repository.fetchRecentAdjustments(),
      ]);
      products = (results[0] as List<Product>).where((p) => p.trackInventory).toList()
        ..sort((a, b) => a.stockQuantity.compareTo(b.stockQuantity));
      adjustments = results[1] as List<InventoryAdjustment>;
    } catch (e) {
      error = 'Failed to load inventory';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> adjustStock({
    required String productId,
    required String employeeId,
    required int quantityChange,
    required String reason,
  }) async {
    isSaving = true;
    notifyListeners();
    try {
      await _repository.createAdjustment(
        productId: productId,
        employeeId: employeeId,
        quantityChange: quantityChange,
        reason: reason,
      );
      await load();
      return true;
    } catch (e) {
      error = 'Failed to save adjustment';
      return false;
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }
}
