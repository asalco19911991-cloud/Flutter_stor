import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/env.dart';
import '../models/category_model.dart';
import '../models/subcategory_model.dart';
import '../models/product_model.dart';
import '../models/order_model.dart';

class SupabaseService {
  static SupabaseClient get client => Supabase.instance.client;

  /// تهيئة الاتصال بـ Supabase عند بدء تشغيل التطبيق
  static Future<void> initialize() async {
    await Supabase.initialize(
      url: AppEnv.supabaseUrl,
      anonKey: AppEnv.supabaseAnonKey,
    );
  }

  // ==============================
  // 1. الأقسام الرئيسية (Categories)
  // ==============================
  static Future<List<CategoryModel>> fetchCategories() async {
    final response = await client
        .from('categories')
        .select()
        .order('sort_order', ascending: true);

    return (response as List)
        .map((e) => CategoryModel.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  // ==============================
  // 2. الأقسام الفرعية - المستوى الأول (Subcategories)
  // ==============================
  static Future<List<SubcategoryModel>> fetchSubcategories({
    String? categoryId,
  }) async {
    var query = client.from('subcategories').select();

    if (categoryId != null && categoryId.isNotEmpty) {
      query = query.eq('category_id', categoryId);
    }

    final response = await query.order('sort_order', ascending: true);

    return (response as List)
        .map((e) => SubcategoryModel.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  // ==============================
  // 3. المنتجات - المستوى الثاني (Products)
  // ==============================
  static Future<List<ProductModel>> fetchProducts({
    String? categoryId,
    String? subcategoryId,
  }) async {
    var query = client.from('products').select();

    if (categoryId != null && categoryId.isNotEmpty) {
      query = query.eq('category_id', categoryId);
    }
    if (subcategoryId != null && subcategoryId.isNotEmpty) {
      query = query.eq('subcategory_id', subcategoryId);
    }

    final response = await query.order('created_at', ascending: false);

    return (response as List)
        .map((e) => ProductModel.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  /// إضافة منتج جديد (للأدمن)
  static Future<void> addProduct(ProductModel product) async {
    await client.from('products').insert(product.toMap());
  }

  /// تعديل منتج أو سعر أو عرض (للأدمن)
  static Future<void> updateProduct(ProductModel product) async {
    final data = product.toMap();
    data['updated_at'] = DateTime.now().toUtc().toIso8601String();
    await client.from('products').update(data).eq('id', product.id);
  }

  /// حذف منتج (للأدمن)
  static Future<void> deleteProduct(String productId) async {
    await client.from('products').delete().eq('id', productId);
  }

  // ==============================
  // 4. الطلبات (Orders)
  // ==============================
  static Future<String> createOrder(OrderModel order) async {
    final insertedOrder = await client
        .from('orders')
        .insert(order.toMap())
        .select('id')
        .single();

    final orderId = insertedOrder['id'].toString();

    if (order.items.isNotEmpty) {
      final itemsData = order.items.map((item) {
        return {
          'order_id': orderId,
          'product_id': item.product.id,
          'product_name': item.product.name,
          'unit_type': item.product.unitType.value,
          'quantity': item.unitQuantity * item.packCount,
          'unit_price': item.product.effectivePrice,
          'subtotal': item.subtotal,
        };
      }).toList();

      await client.from('order_items').insert(itemsData);
    }

    return orderId;
  }

  /// جلب جميع الطلبات (للأدمن)
  static Future<List<OrderModel>> fetchOrders() async {
    final response = await client
        .from('orders')
        .select()
        .order('created_at', ascending: false);

    return (response as List)
        .map((e) => OrderModel.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  // ==============================
  // 5. تسجيل دخول الأدمن (Auth)
  // ==============================
  static Future<AuthResponse> signInAdmin({
    required String email,
    required String password,
  }) async {
    return await client.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  static Future<void> signOut() async {
    await client.auth.signOut();
  }

  static User? get currentUser => client.auth.currentUser;
}