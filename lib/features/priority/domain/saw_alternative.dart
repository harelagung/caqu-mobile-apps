class SawAlternative {
  const SawAlternative({
    required this.name,
    required this.iconCode,
    required this.colorValue,
    required this.expense,
    required this.previousExpense,
    required this.frequency,
    required this.necessity,
  });

  final String name;
  final int iconCode;
  final int colorValue;
  final int expense;

  /// Null when the previous month has no expense rows at all, which is different from a zero for
  /// this category: a new category in a month that has data did grow from nothing.
  final int? previousExpense;
  final int frequency;

  /// 1–5, where 5 is essential. The calculator treats it as a cost criterion.
  final int necessity;

  int get increase {
    final previous = previousExpense;
    if (previous == null) return 0;
    return expense > previous ? expense - previous : 0;
  }
}
