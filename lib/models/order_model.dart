import 'cart_item_model.dart';

class OrderModel {
  final String? id;
  final String customerName;
  final String customerPhone;
  final String deliveryAddress;
  final double totalAmount;
  final String status;
  final DateTime createdAt;
  final List<CartItemModel> items;

  OrderModel({
    this.id,
    required this.customerName,
    required this.customerPhone,
    required this.deliveryAddress,
    required this.totalAmount,
    this.status = 'pending',
    DateTime? createdAt,
    this.items = const [],
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'customer_name': customerName,
      'customer_phone': customerPhone,
      'delivery_address': deliveryAddress,
      'total_amount': totalAmount,
      'status': status,
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }

  factory OrderModel.fromMap(Map<String, dynamic> map) {
    return OrderModel(
      id: map['id']?.toString(),
      customerName: (map['customer_name'] ?? '').toString(),
      customerPhone: (map['customer_phone'] ?? '').toString(),
      deliveryAddress: (map['delivery_address'] ?? '').toString(),
      totalAmount: (map['total_amount'] as num?)?.toDouble() ?? 0,
      status: (map['status'] ?? 'pending').toString(),
      createdAt: DateTime.tryParse(map['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}