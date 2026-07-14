import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

final _rupiahNumberFormat = NumberFormat.decimalPattern('id_ID');

class RupiahInputFormatter extends TextInputFormatter {
  const RupiahInputFormatter({this.maxDigits = 12});

  final int maxDigits;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length > maxDigits) digits = digits.substring(0, maxDigits);
    digits = digits.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    if (digits.isEmpty) return const TextEditingValue();

    final formatted = _rupiahNumberFormat.format(int.parse(digits));
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

String formatRupiahInput(num value) => _rupiahNumberFormat.format(value);

double parseRupiahInput(String value) {
  return double.parse(value.replaceAll(RegExp(r'\D'), ''));
}
