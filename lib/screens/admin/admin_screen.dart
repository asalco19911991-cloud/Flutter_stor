import 'package:flutter/material.dart';

import '../../config/env.dart';
import '../../models/category_model.dart';
import '../../models/subcategory_model.dart';
import '../../models/order_model.dart';
import '../../models/product_model.dart';
import '../../services/supabase_service.dart';
import '../../utils/formatters.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  bool _isAuthenticated = false;
  bool _authLoading = false;
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  bool _loadingData = false;
  List<CategoryModel> _categories = [];
  List<SubcategoryModel> _subcategories = [];
  List<ProductModel> _products = [];
  List<OrderModel> _orders = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    if (!AppEnv.supabaseUrl.startsWith('YOUR_') &&
        SupabaseService.currentUser != null) {
      _isAuthenticated = true;
      _loadAdminData();
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (AppEnv.supabaseUrl.startsWith('YOUR_')) {
      setState(() => _isAuthenticated = true);
      return;
    }

    setState(() => _authLoading = true);
    try {
      await SupabaseService.signInAdmin(
        email: _emailCtrl.text.trim(),
        password: _passwordCtrl.text.trim(),
      );
      if (!mounted) return;
      setState(() => _isAuthenticated = true);
      await _loadAdminData();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('فشل تسجيل الدخول: $e')),
      );
    } finally {
      if (mounted) setState(() => _authLoading = false);
    }
  }

  Future<void> _loadAdminData() async {
    if (AppEnv.supabaseUrl.startsWith('YOUR_')) return;
    setState(() => _loadingData = true);
    try {
      final cats = await SupabaseService.fetchCategories();
      final subs = await SupabaseService.fetchSubcategories();
      final prods = await SupabaseService.fetchProducts();
      final orders = await SupabaseService.fetchOrders();
      if (!mounted) return;
      setState(() {
        _categories = cats;
        _subcategories = subs;
        _products = prods;
        _orders = orders;
        _loadingData = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingData = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطأ في تحميل بيانات الأدمن: $e')),
      );
    }
  }

  Future<void> _openProductForm({ProductModel? existing}) async {
    if (_categories.isEmpty && !AppEnv.supabaseUrl.startsWith('YOUR_')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لا توجد أقسام رئيسية بعد')),
      );
      return;
    }

    String selectedCategoryId = existing?.categoryId ??
        (_categories.isNotEmpty ? _categories.first.id : '1');
    String? selectedSubcategoryId = existing?.subcategoryId;
    ProductUnitType selectedUnit = existing?.unitType ?? ProductUnitType.piece;
    bool isOnOffer = existing?.isOnOffer ?? false;
    bool isAvailable = existing?.isAvailable ?? true;

    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final companyCtrl =
        TextEditingController(text: existing?.companyName ?? '');
    final priceCtrl = TextEditingController(
      text: existing != null ? existing.price.toStringAsFixed(0) : '',
    );
    final offerPriceCtrl = TextEditingController(
      text: existing?.offerPrice != null
          ? existing!.offerPrice!.toStringAsFixed(0)
          : '',
    );
    final imageUrlCtrl = TextEditingController(text: existing?.imageUrl ?? '');

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            final filteredSubs = _subcategories
                .where((s) => s.categoryId == selectedCategoryId)
                .toList();

            if (selectedSubcategoryId != null &&
                !filteredSubs.any((s) => s.id == selectedSubcategoryId)) {
              selectedSubcategoryId = null;
            }

            return AlertDialog(
              title: Text(existing == null ? 'إضافة منتج' : 'تعديل منتج'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_categories.isNotEmpty)
                      DropdownButtonFormField<String>(
                        value: _categories.any((c) => c.id == selectedCategoryId)
                            ? selectedCategoryId
                            : _categories.first.id,
                        decoration: const InputDecoration(
                          labelText: 'القسم الرئيسي',
                        ),
                        items: _categories
                            .map(
                              (c) => DropdownMenuItem(
                                value: c.id,
                                child: Text(c.name),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setDialogState(() {
                              selectedCategoryId = v;
                              selectedSubcategoryId = null;
                            });
                          }
                        },
                      ),
                    if (filteredSubs.isNotEmpty)
                      DropdownButtonFormField<String?>(
                        value: selectedSubcategoryId,
                        decoration: const InputDecoration(
                          labelText: 'القسم الفرعي (اختياري)',
                        ),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('بدون قسم فرعي'),
                          ),
                          ...filteredSubs.map(
                            (s) => DropdownMenuItem<String?>(
                              value: s.id,
                              child: Text(s.name),
                            ),
                          ),
                        ],
                        onChanged: (v) {
                          setDialogState(() => selectedSubcategoryId = v);
                        },
                      ),
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(labelText: 'اسم المنتج'),
                    ),
                    TextField(
                      controller: companyCtrl,
                      decoration: const InputDecoration(labelText: 'اسم الشركة'),
                    ),
                    DropdownButtonFormField<ProductUnitType>(
                      value: selectedUnit,
                      decoration: const InputDecoration(labelText: 'نوع الوحدة'),
                      items: ProductUnitType.values
                          .map(
                            (u) => DropdownMenuItem(
                              value: u,
                              child: Text(u.labelAr),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          setDialogState(() => selectedUnit = v);
                        }
                      },
                    ),
                    TextField(
                      controller: priceCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'السعر (ل.س الجديدة)',
                      ),
                    ),
                    SwitchListTile(
                      title: const Text('تفعيل عرض خاص'),
                      value: isOnOffer,
                      onChanged: (v) => setDialogState(() => isOnOffer = v),
                    ),
                    if (isOnOffer)
                      TextField(
                        controller: offerPriceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'سعر العرض (ل.س الجديدة)',
                        ),
                      ),
                    TextField(
                      controller: imageUrlCtrl,
                      decoration: const InputDecoration(labelText: 'رابط الصورة'),
                    ),
                    SwitchListTile(
                      title: const Text('متوفر للبيع'),
                      value: isAvailable,
                      onChanged: (v) => setDialogState(() => isAvailable = v),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('إلغاء'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('حفظ'),
                ),
              ],
            );
          },
        );
      },
    );

    if (saved != true) return;

    final price = double.tryParse(priceCtrl.text.trim()) ?? 0;
    final offerPrice = double.tryParse(offerPriceCtrl.text.trim());

    final product = ProductModel(
      id: existing?.id ?? '',
      categoryId: selectedCategoryId,
      subcategoryId: selectedSubcategoryId,
      name: nameCtrl.text.trim(),
      companyName: companyCtrl.text.trim().isEmpty
          ? null
          : companyCtrl.text.trim(),
      price: price,
      offerPrice: isOnOffer ? offerPrice : null,
      isOnOffer: isOnOffer,
      unitType: selectedUnit,
      allowedQuantities: existing?.allowedQuantities ??
          ProductModel.defaultQuantitiesFor(selectedUnit),
      imageUrl: imageUrlCtrl.text.trim().isEmpty
          ? null
          : imageUrlCtrl.text.trim(),
      isAvailable: isAvailable,
    );

    if (AppEnv.supabaseUrl.startsWith('YOUR_')) return;

    try {
      if (existing == null) {
        await SupabaseService.addProduct(product);
      } else {
        await SupabaseService.updateProduct(product);
      }
      await _loadAdminData();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر حفظ المنتج: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isAuthenticated) {
      return Scaffold(
        appBar: AppBar(title: const Text('دخول الأدمن')),
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextField(
                controller: _emailCtrl,
                decoration: const InputDecoration(
                  labelText: 'البريد الإلكتروني للأدمن',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _passwordCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'كلمة المرور',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _authLoading ? null : _login,
                  child: _authLoading
                      ? const CircularProgressIndicator()
                      : const Text('تسجيل الدخول'),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('لوحة تحكم الأدمن'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadAdminData,
          ),
          if (!AppEnv.supabaseUrl.startsWith('YOUR_'))
            IconButton(
              icon: const Icon(Icons.logout),
              onPressed: () async {
                await SupabaseService.signOut();
                if (!mounted) return;
                setState(() => _isAuthenticated = false);
              },
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(text: 'المنتجات والعروض'),
            Tab(text: 'الطلبات'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openProductForm(),
        icon: const Icon(Icons.add),
        label: const Text('إضافة منتج'),
      ),
      body: _loadingData
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                // تبويب المنتجات
                ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _products.length,
                  itemBuilder: (context, index) {
                    final p = _products[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        title: Text(
                          '${p.name}${p.isOnOffer ? ' (عرض)' : ''}',
                        ),
                        subtitle: Text(
                          'السعر: ${AppFormatters.formatPrice(p.effectivePrice)} / ${p.unitType.labelAr}'
                          '${p.companyName != null ? ' • ${p.companyName}' : ''}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit),
                              onPressed: () => _openProductForm(existing: p),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () async {
                                if (AppEnv.supabaseUrl.startsWith('YOUR_')) {
                                  return;
                                }
                                await SupabaseService.deleteProduct(p.id);
                                await _loadAdminData();
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                // تبويب الطلبات
                ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _orders.length,
                  itemBuilder: (context, index) {
                    final o = _orders[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        title: Text('${o.customerName} - ${o.customerPhone}'),
                        subtitle: Text(
                          'العنوان: ${o.deliveryAddress}\n'
                          'الإجمالي: ${AppFormatters.formatPrice(o.totalAmount)}',
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
    );
  }
}