enum ProductUnitType {
  piece('piece', 'عدد'),
  kg('kg', 'كيلو'),
  liter('liter', 'لتر');

  final String value;
  final String labelAr;
  const ProductUnitType(this.value, this.labelAr);

  static ProductUnitType fromValue(String? value) {
    switch (value) {
      case 'kg':
        return ProductUnitType.kg;
      case 'liter':
        return ProductUnitType.liter;
      case 'piece':
      default:
        return ProductUnitType.piece;
    }
  }
}

class ProductModel {
  final String id;
  final String categoryId;
  final String? subcategoryId;
  final String name;
  final String? companyName;
  final String? description;
  final double price;
  final double? offerPrice;
  final bool isOnOffer;
  final ProductUnitType unitType;
  final List<double> allowedQuantities;
  final String? imageUrl;
  final bool isAvailable;

  ProductModel({
    required this.id,
    required this.categoryId,
    this.subcategoryId,
    required this.name,
    this.companyName,
    this.description,
    required this.price,
    this.offerPrice,
    this.isOnOffer = false,
    required this.unitType,
    required this.allowedQuantities,
    this.imageUrl,
    this.isAvailable = true,
  });

  double get effectivePrice {
    if (isOnOffer && offerPrice != null && offerPrice! > 0) {
      return offerPrice!;
    }
    return price;
  }

  static List<double> defaultQuantitiesFor(ProductUnitType type) {
    switch (type) {
      case ProductUnitType.kg:
        return [1, 2, 3, 4];
      case ProductUnitType.liter:
        return [1, 2, 4, 8, 16];
      case ProductUnitType.piece:
        return [1, 2, 3];
    }
  }

  factory ProductModel.fromMap(Map<String, dynamic> map) {
    final unit = ProductUnitType.fromValue(map['unit_type']?.toString());
    final rawQty = map['allowed_quantities'];
    List<double> parsedQty = [];

    if (rawQty is List) {
      parsedQty = rawQty
          .map((e) => double.tryParse(e.toString()) ?? 0)
          .where((v) => v > 0)
          .toList();
    }

    return ProductModel(
      id: map['id'].toString(),
      categoryId: (map['category_id'] ?? '').toString(),
      subcategoryId: map['subcategory_id']?.toString(),
      name: (map['name'] ?? '').toString(),
      companyName: map['company_name']?.toString(),
      description: map['description']?.toString(),
      price: (map['price'] as num?)?.toDouble() ?? 0,
      offerPrice: (map['offer_price'] as num?)?.toDouble(),
      isOnOffer: map['is_on_offer'] == true,
      unitType: unit,
      allowedQuantities:
          parsedQty.isNotEmpty ? parsedQty : defaultQuantitiesFor(unit),
      imageUrl: map['image_url']?.toString(),
      isAvailable: map['is_available'] != false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'category_id': categoryId,
      'subcategory_id': subcategoryId,
      'name': name,
      'company_name': companyName,
      'description': description,
      'price': price,
      'offer_price': offerPrice,
      'is_on_offer': isOnOffer,
      'unit_type': unitType.value,
      'allowed_quantities': allowedQuantities,
      'image_url': imageUrl,
      'is_available': isAvailable,
    };
  }
}