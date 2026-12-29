import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/env.dart';
import '../../models/order_model.dart';
import '../../providers/cart_provider.dart';
import '../../services/supabase_service.dart';
import '../../services/whatsapp_service.dart';
import '../../utils/formatters.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitOrder() async {
    final cart = context.read<CartProvider>();
    if (cart.items.isEmpty) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _submitting = true);

    final order = OrderModel(
      customerName: _nameCtrl.text.trim(),
      customerPhone: _phoneCtrl.text.trim(),
      deliveryAddress: _addressCtrl.text.trim(),
      totalAmount: cart.totalAmount,
      status: 'sent_whatsapp',
      items: List.from(cart.items),
    );

    try {
      // حفظ الطلب في Supabase إذا كانت مهيأة
      if (!AppEnv.supabaseUrl.startsWith('YOUR_')) {
        await SupabaseService.createOrder(order);
      }

      // فتح واتساب وإرسال تفاصيل الطلب لصاحب المتجر
      final launched = await WhatsappService.sendOrderViaWhatsapp(order);
      if (!mounted) return;

      if (!launched) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تعذر فتح واتساب تلقائياً، تأكدي من تثبيته.'),
          ),
        );
      } else {
        cart.clear();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم تجهيز الطلب وإرساله لواتساب')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('حدث خطأ أثناء حفظ الطلب: $e')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('سلة المشتريات')),
      body: cart.items.isEmpty
          ? const Center(child: Text('السلة فارغة حالياً'))
          : ListView(
              padding: const EdgeInsets.all(12),
              children: [
                ...List.generate(cart.items.length, (index) {
                  final item = cart.items[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      title: Text(item.product.name),
                      subtitle: Text(
                        'الكمية: ${AppFormatters.formatQty(item.unitQuantity)} ${item.product.unitType.labelAr}  |  '
                        'المجموع: ${AppFormatters.formatPrice(item.subtotal)}',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove_circle_outline),
                            onPressed: () => cart.changePackCount(
                              index,
                              item.packCount - 1,
                            ),
                          ),
                          Text('${item.packCount}'),
                          IconButton(
                            icon: const Icon(Icons.add_circle_outline),
                            onPressed: () => cart.changePackCount(
                              index,
                              item.packCount + 1,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () => cart.removeAt(index),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'بيانات التوصيل',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextFormField(
                            controller: _nameCtrl,
                            decoration: const InputDecoration(
                              labelText: 'الاسم الكامل',
                              border: OutlineInputBorder(),
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'يرجى إدخال الاسم'
                                : null,
                          ),
                          const SizedBox(height: 10),
                          TextFormField(
                            controller: _phoneCtrl,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(
                              labelText: 'رقم الهاتف',
                              border: OutlineInputBorder(),
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'يرجى إدخال رقم الهاتف'
                                : null,
                          ),
                          const SizedBox(height: 10),
                          TextFormField(
                            controller: _addressCtrl,
                            maxLines: 2,
                            decoration: const InputDecoration(
                              labelText: 'العنوان بالتفصيل',
                              border: OutlineInputBorder(),
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'يرجى إدخال العنوان'
                                : null,
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'عدد المنتجات: ${cart.distinctProductsCount}  |  الإجمالي: ${AppFormatters.formatPrice(cart.totalAmount)}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF25D366),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            onPressed: _submitting ? null : _submitOrder,
                            icon: _submitting
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.send),
                            label: const Text('إرسال الطلب عبر واتساب'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}