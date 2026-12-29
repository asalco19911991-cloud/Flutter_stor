import 'package:intl/intl.dart';
import '../config/env.dart';

class AppFormatters {
  static final NumberFormat _priceFormat = NumberFormat('#,##0', 'en_US');

  static String formatPrice(num amount) {
    return '${_priceFormat.format(amount)} ${AppEnv.currencyLabel}';
  }

  static String formatQty(double qty) {
    if (qty == qty.roundToDouble()) {
      return qty.toInt().toString();
    }
    return qty.toString();
  }
}