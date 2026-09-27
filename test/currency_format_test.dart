import 'package:caqu/core/utils/currency_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatRupiah', () {
    test('uses id_ID dot grouping, not commas', () {
      expect(formatRupiah(0), 'Rp 0');
      expect(formatRupiah(7), 'Rp 7');
      expect(formatRupiah(999), 'Rp 999');
      expect(formatRupiah(1000), 'Rp 1.000');
    });

    test('separates each thousands group', () {
      expect(formatRupiah(45000), 'Rp 45.000');
      expect(formatRupiah(1500000), 'Rp 1.500.000');
      expect(formatRupiah(123456789), 'Rp 123.456.789');
    });

    test('never renders a decimal separator', () {
      // Dots are the thousands separator in id_ID; the decimal separator is a comma, and
      // there must never be one.
      for (final amount in [1, 99, 100, 1001, 999999, 123456789]) {
        expect(formatRupiah(amount), isNot(contains(',')));
      }
    });

    test('separates symbol from the figure with a plain space', () {
      // NumberFormat.currency for id_ID emits no separator at all, and some locales emit a
      // non-breaking space. Both are invisible in a diff and break an exact comparison.
      expect(formatRupiah(1000).codeUnitAt(2), 0x20);
      expect(formatRupiah(1000), isNot(contains('\u00a0')));
    });

    test('round-trips the digits after stripping the prefix and separators', () {
      for (final amount in [0, 1, 999, 1000, 45000, 1500000, 123456789]) {
        final digits = formatRupiah(amount).replaceFirst('Rp ', '').replaceAll('.', '');
        expect(int.parse(digits), amount);
      }
    });
  });

  group('formatRupiahSigned', () {
    test('prefixes income with a plus', () {
      expect(formatRupiahSigned(5000000, isIncome: true), '+Rp 5.000.000');
    });

    test('prefixes expense with a minus sign, not a hyphen', () {
      final formatted = formatRupiahSigned(45000, isIncome: false);
      expect(formatted, '\u2212Rp 45.000');
      expect(formatted, isNot(contains('-')));
    });

    test('keeps the amount positive in both directions', () {
      expect(formatRupiahSigned(1000, isIncome: true), contains('1.000'));
      expect(formatRupiahSigned(1000, isIncome: false), contains('1.000'));
    });
  });
}
