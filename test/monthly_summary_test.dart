import 'package:caqu/features/transaction/domain/monthly_summary.dart';
import 'package:flutter_test/flutter_test.dart';

/// T25. Two integers and a subtraction, but the interesting part is what an empty period is.
/// `SUM` over zero rows returns SQL `NULL`, and a `MonthlySummary` built from that would make
/// every caller in the app carry a null check. The repository coalesces, and the value that
/// arrives here is zeros.
void main() {
  group('net', () {
    test('is income minus expense', () {
      const summary = MonthlySummary(totalExpense: 10000, totalIncome: 40000);
      expect(summary.net, 30000);
    });

    test('is negative when spending exceeds income', () {
      const summary = MonthlySummary(totalExpense: 7000, totalIncome: 2000);
      expect(summary.net, -5000);
    });

    test('is zero for an empty period, not null', () {
      expect(MonthlySummary.empty.net, 0);
      expect(MonthlySummary.empty.totalExpense, 0);
      expect(MonthlySummary.empty.totalIncome, 0);
    });
  });

  group('isEmpty', () {
    test('is true only when both directions are zero', () {
      expect(MonthlySummary.empty.isEmpty, isTrue);
      expect(const MonthlySummary(totalExpense: 0, totalIncome: 1).isEmpty, isFalse);
      expect(const MonthlySummary(totalExpense: 1, totalIncome: 0).isEmpty, isFalse);
    });

    test('is false even when the net cancels out to zero', () {
      // Two rows that offset are still two rows. Treating a zero net as empty would hide them.
      const summary = MonthlySummary(totalExpense: 5000, totalIncome: 5000);
      expect(summary.net, 0);
      expect(summary.isEmpty, isFalse);
    });
  });
}
