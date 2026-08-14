import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../models/category.dart';
import '../models/product.dart';

class ProductRepository {
  SupabaseClient get _client => SupabaseConfig.client;

  Future<List<Product>> fetchProducts() async {
    final rows = await _client.from('products').select().order('name');
    return rows.map(Product.fromMap).toList();
  }

  Future<List<ProductCategory>> fetchCategories() async {
    final rows = await _client.from('categories').select().order('sort_order');
    return rows.map(ProductCategory.fromMap).toList();
  }

  Future<ProductCategory> createCategory(String name) async {
    final row = await _client.from('categories').insert({'name': name}).select().single();
    return ProductCategory.fromMap(row);
  }

  Future<Product> createProduct(Product product) async {
    final row = await _client.from('products').insert(product.toInsertMap()).select().single();
    return Product.fromMap(row);
  }

  Future<Product> updateProduct(String id, Product product) async {
    final row = await _client.from('products').update(product.toInsertMap()).eq('id', id).select().single();
    return Product.fromMap(row);
  }

  Future<void> setActive(String id, bool isActive) async {
    await _client.from('products').update({'is_active': isActive}).eq('id', id);
  }

  Future<void> deleteProduct(String id) async {
    await _client.from('products').delete().eq('id', id);
  }

  Future<String> uploadPhoto({required String productId, required Uint8List bytes, required String fileExt}) async {
    final path = '$productId.$fileExt';
    await _client.storage.from('product-photos').uploadBinary(
      path,
      bytes,
      fileOptions: const FileOptions(upsert: true),
    );
    return _client.storage.from('product-photos').getPublicUrl(path);
  }
}
