import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/env.dart';
import '../../models/category_model.dart';
import '../../models/subcategory_model.dart';
import '../../models/product_model.dart';
import '../../providers/cart_provider.dart';
import '../../services/supabase_service.dart';
import '../../utils/formatters.dart';
import 'cart_screen.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback? onOpenAdmin;

  const HomeScreen({super.key, this.onOpenAdmin});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _loading = true;
  String? _error;
  List<CategoryModel> _categories = [];
  List<SubcategoryModel> _subcategories = [];
  List<ProductModel> _products = [];
  String? _selectedCategoryId;
  String? _selectedSubcategoryId;

  // تخزين الكمية المختارة لكل منتج (كيلو / لتر / عدد)
  final Map<String, double> _selectedQtyByProduct = {};

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      // التحقق من تهيئة Supabase قبل الاستعلام
      if (AppEnv.supabaseUrl.startsWith('YOUR_')) {
        setState(() {
          _categories = [
            CategoryModel(id: '1', name: 'مواد غذائية', sortOrder: 1),
            CategoryModel(id: '2', name: 'منظفات', sortOrder: 2),
            CategoryModel(id: '3', name: 'قرطاسية مدرسية', sortOrder: 3),
            CategoryModel(id: '4', name: 'ألعاب أطفال', sortOrder: 4),
          ];
          _subcategories = [];
          _products = [];
          _loading = false;
        });
        return;
      }

      final cats = await SupabaseService.fetchCategories();
      final subs = _selectedCategoryId == null
          ? <SubcategoryModel>[]
          : await SupabaseService.fetchSubcategories(
              categoryId: _selectedCategoryId,
            );
      final prods = await SupabaseService.fetchProducts(
        categoryId: _selectedCategoryId,
        subcategoryId: _selectedSubcategoryId,
      );

      if (!mounted) return;
      setState(() {
        _categories = cats;
        _subcategories = subs;
        _products = prods.where((p) => p.isAvailable).toList();
        for (final p in _products) {
          _selectedQtyByProduct.putIfAbsent(
            p.id,
            () => p.allowedQuantities.isNotEmpty
                ? p.allowedQuantities.first
                : 1,
          );
        }
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'تعذر تحميل البيانات: $e';
        _loading = false;
      });
    }
  }

  Future<void> _selectCategory(String? categoryId) async {
    setState(() {
      _selectedCategoryId = categoryId;
      _selectedSubcategoryId = null;
    });
    await _loadData();
  }

  Future<void> _selectSubcategory(String? subcategoryId) async {
    setState(() => _selectedSubcategoryId = subcategoryId);
    await _loadData();
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppEnv.storeName),
        actions: [
          if (widget.onOpenAdmin != null)
            IconButton(
              tooltip: 'لوحة الأدمن',
              icon: const Icon(Icons.admin_panel_settings),
              onPressed: widget.onOpenAdmin,
            ),
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                tooltip: 'السلة',
                icon: const Icon(Icons.shopping_cart),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const CartScreen()),
                  );
                },
              ),
              if (cart.distinctProductsCount > 0)
                Positioned(
                  top: 6,
                  right: 6,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${cart.distinctProductsCount}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: Column(
          children: [
            // شريط الأقسام الرئيسية
            SizedBox(
              height: 54,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: ChoiceChip(
                      label: const Text('الكل'),
                      selected: _selectedCategoryId == null,
                      onSelected: (_) => _selectCategory(null),
                    ),
                  ),
                  ..._categories.map(
                    (cat) => Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: ChoiceChip(
                        label: Text(cat.name),
                        selected: _selectedCategoryId == cat.id,
                        onSelected: (_) => _selectCategory(cat.id),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // شريط الأقسام الفرعية (المستوى الأول) عند اختيار قسم رئيسي
            if (_subcategories.isNotEmpty)
              SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: ChoiceChip(
                        label: const Text('كل الفرعي'),
                        selected: _selectedSubcategoryId == null,
                        onSelected: (_) => _selectSubcategory(null),
                      ),
                    ),
                    ..._subcategories.map(
                      (sub) => Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: ChoiceChip(
                          label: Text(sub.name),
                          selected: _selectedSubcategoryId == sub.id,
                          onSelected: (_) => _selectSubcategory(sub.id),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            // محتوى المنتجات
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(_error!, textAlign: TextAlign.center),
                          ),
                        )
                      : _products.isEmpty
                          ? const Center(
                              child: Text(
                                'لا توجد منتجات معروضة حالياً.\nأضيفي منتجات من لوحة الأدمن أو اربطي Supabase.',
                                textAlign: TextAlign.center,
                              ),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.all(12),
                              itemCount: _products.length,
                              itemBuilder: (context, index) {
                                final product = _products[index];
                                final selectedQty = _selectedQtyByProduct[
                                        product.id] ??
                                    (product.allowedQuantities.isNotEmpty
                                        ? product.allowedQuantities.first
                                        : 1);

                                return _ProductCard(
                                  product: product,
                                  selectedQty: selectedQty,
                                  onQtyChanged: (qty) {
                                    setState(() {
                                      _selectedQtyByProduct[product.id] = qty;
                                    });
                                  },
                                  onAddToCart: () {
                                    context.read<CartProvider>().addOrUpdateItem(
                                          product: product,
                                          unitQuantity: selectedQty,
                                          packCount: 1,
                                        );
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'تمت إضافة ${product.name} إلى السلة',
                                        ),
                                        duration: const Duration(seconds: 1),
                                      ),
                                    );
                                  },
                                );
                              },
                            ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: cart.items.isEmpty
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                color: Colors.white,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'الإجمالي: ${AppFormatters.formatPrice(cart.totalAmount)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const CartScreen()),
                        );
                      },
                      icon: const Icon(Icons.shopping_bag),
                      label: Text('إتمام الطلب (${cart.distinctProductsCount})'),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  final ProductModel product;
  final double selectedQty;
  final ValueChanged<double> onQtyChanged;
  final VoidCallback onAddToCart;

  const _ProductCard({
    required this.product,
    required this.selectedQty,
    required this.onQtyChanged,
    required this.onAddToCart,
  });

  @override
  Widget build(BuildContext context) {
    final unitPriceTotal = product.effectivePrice * selectedQty;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: 82,
                    height: 82,
                    child: (product.imageUrl != null &&
                            product.imageUrl!.isNotEmpty)
                        ? CachedNetworkImage(
                            imageUrl: product.imageUrl!,
                            fit: BoxFit.cover,
                            errorWidget: (_, __, ___) => const Icon(
                              Icons.inventory_2,
                              size: 40,
                            ),
                          )
                        : Container(
                            color: Colors.grey.shade200,
                            child: const Icon(Icons.inventory_2, size: 40),
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              product.name,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          if (product.isOnOffer)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.orange.shade100,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'عرض',
                                style: TextStyle(
                                  color: Colors.deepOrange,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                        ],
                      ),
                      if (product.companyName != null &&
                          product.companyName!.isNotEmpty)
                        Text(
                          'الشركة: ${product.companyName}',
                          style: TextStyle(
                            color: Colors.grey.shade700,
                            fontSize: 13,
                          ),
                        ),
                      const SizedBox(height: 6),
                      if (product.isOnOffer && product.offerPrice != null) ...[
                        Text(
                          AppFormatters.formatPrice(product.price),
                          style: const TextStyle(
                            decoration: TextDecoration.lineThrough,
                            color: Colors.grey,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          'سعر العرض: ${AppFormatters.formatPrice(product.offerPrice!)} / ${product.unitType.labelAr}',
                          style: const TextStyle(
                            color: Colors.green,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ] else
                        Text(
                          'السعر: ${AppFormatters.formatPrice(product.price)} / ${product.unitType.labelAr}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('الكمية (${product.unitType.labelAr}):'),
                ...product.allowedQuantities.map((qty) {
                  return ChoiceChip(
                    label: Text(AppFormatters.formatQty(qty)),
                    selected: selectedQty == qty,
                    onSelected: (_) => onQtyChanged(qty),
                  );
                }),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'المجموع: ${AppFormatters.formatPrice(unitPriceTotal)}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                ElevatedButton.icon(
                  onPressed: onAddToCart,
                  icon: const Icon(Icons.add_shopping_cart),
                  label: const Text('أضف للسلة'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}