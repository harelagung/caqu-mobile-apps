import 'saw_result.dart';

class PriorityData {
  const PriorityData({
    required this.month,
    required this.totalExpense,
    required this.previousTotalExpense,
    required this.hasPreviousMonthData,
    required this.results,
  });

  final DateTime month;
  final int totalExpense;
  final int previousTotalExpense;
  final bool hasPreviousMonthData;
  final List<SawResult> results;

  bool get isEmpty => totalExpense == 0;
}
