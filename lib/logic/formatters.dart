import 'package:intl/intl.dart';

String moneyText(double value) =>
    'Rs ${NumberFormat('#,##0.##', 'en_US').format(value)}';
String dateKey(DateTime value) => DateFormat('yyyy-MM-dd').format(value);
String dateLabel(String value) =>
    DateFormat('dd MMM yyyy').format(DateTime.parse(value));
String numberText(double n) => n == n.truncateToDouble()
    ? n.toStringAsFixed(0)
    : n.toStringAsFixed(2).replaceFirst(RegExp(r'0$'), '');

double? parseAmount(String text) {
  final number = double.tryParse(text.trim());
  return number != null && number.isFinite && number >= 0 && number <= 10000000
      ? number
      : null;
}

String? amountError(
  String? value, {
  bool required = false,
  bool positive = false,
}) {
  final input = value?.trim() ?? '';
  if (input.isEmpty) return required ? 'Enter a value' : null;
  final number = parseAmount(input);
  if (number == null || (positive && number <= 0)) {
    return positive
        ? 'Enter a positive number'
        : 'Enter a valid non-negative number';
  }
  return null;
}

int? parseQuantity(String value) {
  final n = int.tryParse(value.trim());
  return n != null && n >= 1 && n <= 999 ? n : null;
}
