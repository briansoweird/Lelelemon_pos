import 'package:flutter/foundation.dart';

import '../../../core/constants/app_constants.dart';
import '../../products/models/product.dart';
import '../data/order_repository.dart';
import '../models/cart_item.dart';

enum DiscountType {
  none,
  pwd,
  senior;

  String get label {
    switch (this) {
      case DiscountType.none:
        return 'None';
      case DiscountType.pwd:
        return 'PWD';
      case DiscountType.senior:
        return 'Senior Citizen';
    }
  }
}

class CartProvider extends ChangeNotifier {
  CartProvider({OrderRepository? repository}) : _repository = repository ?? OrderRepository();

  final OrderRepository _repository;

  final List<CartItem> _items = [];
  bool isCheckingOut = false;
  String? error;
  double taxRate = AppConstants.taxRate;
  double pwdDiscountRate = 0.20;
  double seniorDiscountRate = 0.20;
  DiscountType discountType = DiscountType.none;

  List<CartItem> get items => List.unmodifiable(_items);

  void setTaxRate(double rate) {
    if (rate == taxRate) return;
    taxRate = rate;
    notifyListeners();
  }

  void setDiscountRates({required double pwdRate, required double seniorRate}) {
    if (pwdRate == pwdDiscountRate && seniorRate == seniorDiscountRate) return;
    pwdDiscountRate = pwdRate;
    seniorDiscountRate = seniorRate;
    notifyListeners();
  }

  void setDiscountType(DiscountType type) {
    discountType = type;
    notifyListeners();
  }

  double get discountRate => switch (discountType) {
        DiscountType.none => 0,
        DiscountType.pwd => pwdDiscountRate,
        DiscountType.senior => seniorDiscountRate,
      };

  double get subtotal => _items.fold(0, (sum, item) => sum + item.subtotal);
  double get discountAmount => subtotal * discountRate;
  double get taxableAmount => subtotal - discountAmount;
  // PWD/Senior purchases are VAT-exempt, so no tax applies once discounted.
  double get taxAmount => discountType == DiscountType.none ? taxableAmount * taxRate : 0;
  double get total => taxableAmount + taxAmount;
  bool get isEmpty => _items.isEmpty;

  void addProduct(Product product) {
    final existing = _items.where((i) => i.product.id == product.id).firstOrNull;
    if (existing != null) {
      existing.quantity++;
    } else {
      _items.add(CartItem(product: product));
    }
    notifyListeners();
  }

  void updateQuantity(String productId, int quantity) {
    if (quantity <= 0) {
      _items.removeWhere((i) => i.product.id == productId);
    } else {
      _items.firstWhere((i) => i.product.id == productId).quantity = quantity;
    }
    notifyListeners();
  }

  void removeItem(String productId) {
    _items.removeWhere((i) => i.product.id == productId);
    notifyListeners();
  }

  void clear() {
    _items.clear();
    discountType = DiscountType.none;
    notifyListeners();
  }

  Future<bool> checkout({
    required String employeeId,
    required String paymentMethod,
    double? amountTendered,
  }) async {
    if (_items.isEmpty) return false;
    isCheckingOut = true;
    error = null;
    notifyListeners();
    try {
      await _repository.createOrder(
        employeeId: employeeId,
        items: _items,
        subtotal: subtotal,
        discountAmount: discountAmount,
        taxAmount: taxAmount,
        total: total,
        paymentMethod: paymentMethod,
        amountTendered: amountTendered,
        changeDue: amountTendered != null ? amountTendered - total : null,
        notes: discountType == DiscountType.none ? null : '${discountType.label} discount applied',
      );
      clear();
      return true;
    } catch (e) {
      error = 'Checkout failed. Please try again.';
      return false;
    } finally {
      isCheckingOut = false;
      notifyListeners();
    }
  }
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
