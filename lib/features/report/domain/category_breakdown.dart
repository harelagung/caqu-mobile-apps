/// One row of the per-category expense breakdown.
///
/// [kategoriId] is null for the uncategorised group. Those transactions are still somebody's
/// money, so they get a row rather than vanishing from the report — see `DATABASE.md` §5.3.
class CategoryBreakdown {
  const CategoryBreakdown({
    required this.kategoriId,
    required this.nama,
    required this.iconCode,
    required this.colorValue,
    required this.total,
  });

  final int? kategoriId;
  final String nama;
  final int iconCode;
  final int colorValue;
  final int total;

  bool get isUncategorised => kategoriId == null;

  /// Fraction of the period's total expense. Pass the grand total in rather than storing the
  /// share, so the two cannot disagree.
  double shareOf(int grandTotal) => grandTotal == 0 ? 0 : total / grandTotal;
}
