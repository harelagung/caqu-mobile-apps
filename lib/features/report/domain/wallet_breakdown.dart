/// One row of the per-wallet income breakdown.
///
/// [dompetId] is null for income written without a wallet, or left behind by a wallet delete. That
/// money is still somebody's money, so it gets a row rather than vanishing from the report, the
/// same rule the category breakdown follows for an uncategorised expense.
class WalletBreakdown {
  const WalletBreakdown({
    required this.dompetId,
    required this.nama,
    required this.total,
  });

  final int? dompetId;
  final String nama;
  final int total;

  bool get isUnassigned => dompetId == null;

  /// Fraction of the period's total income. Pass the grand total in rather than storing the share,
  /// so the two cannot disagree.
  double shareOf(int grandTotal) => grandTotal == 0 ? 0 : total / grandTotal;
}
