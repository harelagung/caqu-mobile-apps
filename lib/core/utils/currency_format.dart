import 'package:intl/intl.dart';

final NumberFormat _grouped = NumberFormat('#,###', 'id_ID');

/// Whole rupiah, no decimals. `formatRupiah(45000)` gives `Rp 45.000`.
///
/// Grouping goes through `id_ID`, which separates thousands with dots. Hand-rolling a
/// separator here is how one screen ends up right and another wrong.
///
/// The `Rp ` prefix is concatenated rather than handed to `NumberFormat.currency`, because the
/// `id_ID` currency pattern emits no separator between symbol and number and produces
/// `Rp45.000`. The grouping is the locale-sensitive part and still comes from `intl`.
String formatRupiah(int amount) => 'Rp ${_grouped.format(amount)}';

/// The same grouping without the currency symbol, for a field the user is still typing into:
/// `formatRupiahDigits(45000)` gives `45.000`. Shares [_grouped] with [formatRupiah] so the
/// field and the rows that list the same number cannot disagree about the separator.
String formatRupiahDigits(int amount) => _grouped.format(amount);

/// The form a transaction row shows, where direction is stated by the sign rather than by
/// colour alone. `amount` stays positive; `isIncome` decides the prefix.
String formatRupiahSigned(int amount, {required bool isIncome}) {
  final sign = isIncome ? '+' : '\u2212';
  return '$sign${formatRupiah(amount)}';
}

/// A balance, which has no direction of its own. A negative balance keeps its minus sign and its
/// magnitude — `formatRupiah` on a negative int would read `Rp -50.000`, with a hyphen where
/// the typographic minus belongs.
String formatRupiahBalance(int balance) =>
    balance < 0 ? '\u2212${formatRupiah(balance.abs())}' : formatRupiah(balance);
