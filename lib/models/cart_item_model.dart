import 'product_model.dart';

class CartItemModel {
  final ProductModel product;
  final double unitQuantity; // مثال: 1، 2، 4، 8، 16 (كيلو أو لتر أو عدد)
  final int packCount;     // عدد الوحدات/العبوات المختارة من هذا المنتج

  CartItemModel({
    required this.product,
    required this.unitQuantity,
    this.packCount = 1,
  });

  double get subtotal => product.effectivePrice * unitQuantity * packCount;

  CartItemModel copyWith({
    ProductModel? product,
    double? unitQuantity,
    int? packCount,
  }) {
    return CartItemModel(
      product: product ?? this.product,
      unitQuantity: unitQuantity ?? this.unitQuantity,
      packCount: packCount ?? this.packCount,
    );
  }
}