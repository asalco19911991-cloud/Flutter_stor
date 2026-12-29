import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/env.dart';
import '../models/order_model.dart';

class WhatsappService {
  /// تنسيق نص رسالة الطلب بالكامل
  static String buildOrderMessage(OrderModel order) {
    final buffer = StringBuffer();
    final formattedDate =
        DateFormat('yyyy-MM-dd  hh:mm a').format(order.createdAt);

    buffer.writeln('🛒 *طلب جديد من ${AppEnv.storeName}*');
    buffer.writeln('━━━━━━━━━━━━━━━━');
    buffer.writeln('👤 *الاسم:* ${order.customerName}');
    buffer.writeln('📞 *الهاتف:* ${order.customerPhone}');
    buffer.writeln('📍 *العنوان:* ${order.deliveryAddress}');
    buffer.writeln('🕒 *التاريخ والوقت:* $formattedDate');
    buffer.writeln('━━━━━━━━━━━━━━━━');
    buffer.writeln('📦 *تفاصيل الطلب:*');

    for (var i = 0; i < order.items.length; i++) {
      final item = order.items[i];
      final unitLabel = item.product.unitType.labelAr;
      final companyText =
          (item.product.companyName != null && item.product.companyName!.isNotEmpty)
              ? ' (${item.product.companyName})'
              : '';

      buffer.writeln(
        '${i + 1}. ${item.product.name}$companyText\n'
        '   الكمية: ${item.unitQuantity} $unitLabel × ${item.packCount} وحدة\n'
        '   المجموع: ${item.subtotal.toStringAsFixed(0)} ${AppEnv.currencyLabel}',
      );
    }

    buffer.writeln('━━━━━━━━━━━━━━━━');
    buffer.writeln(
      '💰 *الإجمالي الكلي:* ${order.totalAmount.toStringAsFixed(0)} ${AppEnv.currencyLabel}',
    );

    return buffer.toString();
  }

  /// فتح واتساب وإرسال رسالة الطلب لصاحب المتجر
  static Future<bool> sendOrderViaWhatsapp(OrderModel order) async {
    final message = buildOrderMessage(order);
    final encodedMessage = Uri.encodeComponent(message);
    final phone = AppEnv.storeWhatsappNumber;

    final uri = Uri.parse('https://wa.me/$phone?text=$encodedMessage');

    if (await canLaunchUrl(uri)) {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
    return false;
  }
}