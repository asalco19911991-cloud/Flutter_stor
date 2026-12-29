import 'package:flutter/foundation.dart';
import '../models/cart_item_model.dart';
import '../models/product_model.dart';

class CartProvider extends ChangeNotifier {
  final List<CartItemModel> _items = [];

  List<CartItemModel> get items => List.unmodifiable(_items);

  int get distinctProductsCount => _items.length;

  int get totalPacksCount =>
      _items.fold(0, (sum, item) => sum + item.packCount);

  double get totalAmount =>
      _items.fold(0.0, (sum, item) => sum + item.subtotal);

  void addOrUpdateItem({
    required ProductModel product,
    required double unitQuantity,
    int packCount = 1,
  }) {
    final index = _items.indexWhere(
      (e) => e.product.id == product.id && e.unitQuantity == unitQuantity,
    );

    if (index >= 0) {
      final current = _items[index];
      _items[index] = current.copyWith(packCount: current.packCount + packCount);
    } else {
      _items.add(
        CartItemModel(
          product: product,
          unitQuantity: unitQuantity,
          packCount: packCount,
        ),
      );
    }
    notifyListeners();
  }

  void changePackCount(int index, int newCount) {
    if (index < 0 || index >= _items.length) return;
    if (newCount <= 0) {
      _items.removeAt(index);
    } else {
      _items[index] = _items[index].copyWith(packCount: newCount);
    }
    notifyListeners();
  }

  void removeAt(int index) {
    if (index < 0 || index >= _items.length) return;
    _items.removeAt(index);
    notifyListeners();
  }

  void clear() {
    _items.clear();
    notifyListeners();
  }
}