import 'package:intl/intl.dart';

final _currencyFormatter = NumberFormat.currency(symbol: '₹', decimalDigits: 0);
final _compactFormatter = NumberFormat.compactCurrency(symbol: '₹', decimalDigits: 1);
final _timeFormatter = DateFormat('EEE, MMM d · h:mm a');

String formatCurrency(num value) => _currencyFormatter.format(value);

String formatCompactCurrency(num value) => _compactFormatter.format(value);

String formatTimestamp(DateTime value) => _timeFormatter.format(value);

String formatHours(num hours) {
  if (hours < 1) {
    final minutes = (hours * 60).round();
    return '${minutes}m';
  }
  return '${hours.toStringAsFixed(1)}h';
}
