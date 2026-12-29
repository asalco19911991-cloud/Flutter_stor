class SubcategoryModel {
  final String id;
  final String categoryId;
  final String name;
  final String? description;
  final String? imageUrl;
  final int sortOrder;

  SubcategoryModel({
    required this.id,
    required this.categoryId,
    required this.name,
    this.description,
    this.imageUrl,
    this.sortOrder = 0,
  });

  factory SubcategoryModel.fromMap(Map<String, dynamic> map) {
    return SubcategoryModel(
      id: map['id'].toString(),
      categoryId: (map['category_id'] ?? '').toString(),
      name: (map['name'] ?? '').toString(),
      description: map['description']?.toString(),
      imageUrl: map['image_url']?.toString(),
      sortOrder: (map['sort_order'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'category_id': categoryId,
      'name': name,
      'description': description,
      'image_url': imageUrl,
      'sort_order': sortOrder,
    };
  }
}