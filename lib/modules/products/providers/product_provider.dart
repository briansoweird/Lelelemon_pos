import 'package:flutter/foundation.dart';

import '../data/product_repository.dart';
import '../models/category.dart';
import '../models/product.dart';

class ProductProvider extends ChangeNotifier {
  ProductProvider({ProductRepository? repository}) : _repository = repository ?? ProductRepository();

  final ProductRepository _repository;

  List<Product> _products = [];
  List<ProductCategory> categories = [];
  bool isLoading = false;
  String? error;
  String searchQuery = '';
  String? categoryFilter;

  List<Product> get products {
    return _products.where((p) {
      final matchesSearch = searchQuery.isEmpty ||
          p.name.toLowerCase().contains(searchQuery.toLowerCase()) ||
          (p.sku?.toLowerCase().contains(searchQuery.toLowerCase()) ?? false);
      final matchesCategory = categoryFilter == null || p.categoryId == categoryFilter;
      return matchesSearch && matchesCategory;
    }).toList();
  }

  List<Product> get activeProductsForSale => products.where((p) => p.isActive).toList();

  Future<void> load() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      final results = await Future.wait([_repository.fetchProducts(), _repository.fetchCategories()]);
      _products = results[0] as List<Product>;
      categories = results[1] as List<ProductCategory>;
    } catch (e) {
      error = 'Failed to load products';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void setSearchQuery(String value) {
    searchQuery = value;
    notifyListeners();
  }

  void setCategoryFilter(String? categoryId) {
    categoryFilter = categoryId;
    notifyListeners();
  }

  Future<void> createProduct(Product product) async {
    await _repository.createProduct(product);
    await load();
  }

  Future<void> updateProduct(String id, Product product) async {
    await _repository.updateProduct(id, product);
    await load();
  }

  Future<void> setActive(String id, bool isActive) async {
    await _repository.setActive(id, isActive);
    await load();
  }

  Future<void> deleteProduct(String id) async {
    await _repository.deleteProduct(id);
    await load();
  }

  Future<ProductCategory> createCategory(String name) async {
    final category = await _repository.createCategory(name);
    await load();
    return category;
  }
}
