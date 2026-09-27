/// Totals for one period. Pure arithmetic on two integers, so it is unit tested directly with
/// no database and no widget tree.
///
/// `SUM` over zero rows returns SQL `NULL`, not 0. The repository coalesces, so an empty period
/// arrives here as zeros rather than nulls that every caller has to remember to guard.
class MonthlySummary {
  const MonthlySummary({required this.totalExpense, required this.totalIncome});

  final int totalExpense;
  final int totalIncome;

  int get net => totalIncome - totalExpense;

  bool get isEmpty => totalExpense == 0 && totalIncome == 0;

  static const empty = MonthlySummary(totalExpense: 0, totalIncome: 0);
}
