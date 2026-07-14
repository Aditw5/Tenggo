import 'package:flutter_test/flutter_test.dart';
import 'package:tenggo/shared/formatters/rupiah_input_formatter.dart';

void main() {
  const formatter = RupiahInputFormatter();

  test('formats digits with Indonesian thousands separators', () {
    final result = formatter.formatEditUpdate(
      TextEditingValue.empty,
      const TextEditingValue(text: '20000'),
    );

    expect(result.text, '20.000');
    expect(result.selection.baseOffset, 6);
  });

  test('parses formatted rupiah to numeric backend value', () {
    expect(parseRupiahInput('20.000'), 20000);
    expect(formatRupiahInput(1250000), '1.250.000');
  });
}
