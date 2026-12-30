import 'package:intl/intl.dart';

final _fmt = NumberFormat.currency(locale: 'en_KE', symbol: 'KES ', decimalDigits: 2);

String formatCurrency(double amount) => _fmt.format(amount);

String formatPrice(double amount) {
  if (amount == amount.roundToDouble()) {
    return 'KES ${amount.round()}';
  }
  return 'KES ${amount.toStringAsFixed(2)}';
}
