import 'package:flutter/services.dart';

import 'currency_format.dart';

final thousandSeparatorFormatter = _ThousandsSeparatorFormatter();

/// Regroups the rupiah field on every keystroke, so the number reads `45.000` while it is being
/// typed instead of after it is saved.
///
/// Strips everything that is not a digit first, which covers a paste of `Rp 1.500.000` as well as
/// the numeric keyboard, and leaves the caret at the end: an edit in the middle of the number
/// moves it right, which is the one behaviour here worth knowing about.
class _ThousandsSeparatorFormatter extends TextInputFormatter {
  /// `int.parse` throws past the int64 range, and a paste is a trust boundary. Fifteen digits is
  /// 999.999.999.999.999 rupiah, so the ceiling costs nothing real.
  static const _maxDigits = 15;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length > _maxDigits) return oldValue;
    final text = digits.isEmpty ? '' : formatRupiahDigits(int.parse(digits));
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
