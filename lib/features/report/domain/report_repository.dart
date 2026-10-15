import 'package:caqu/features/report/domain/category_breakdown.dart';
import 'package:caqu/features/report/domain/wallet_breakdown.dart';
import 'package:caqu/features/transaction/domain/monthly_summary.dart';

/// Pure Dart. The sqflite implementation lives in `../data/`.
abstract interface class ReportRepository {
  /// Q_SUMMARY in `DATABASE.md` §5.2.
  Future<MonthlySummary> monthlySummary({required DateTime from, required DateTime to});

  /// Q_BREAKDOWN in `DATABASE.md` §5.3. Expense only, largest first.
  Future<List<CategoryBreakdown>> categoryBreakdown({
    required DateTime from,
    required DateTime to,
  });

  /// Q_INCOME_BY_WALLET in `DATABASE.md` §5.3. Income only, largest first. The income side of the
  /// report, grouped by wallet because an income row carries no category.
  Future<List<WalletBreakdown>> incomeByWallet({
    required DateTime from,
    required DateTime to,
  });

  /// Q_BALANCE in `DATABASE.md` §5.4. Not date-scoped — a balance is a balance. The
  /// period-scoped figure is `MonthlySummary.net`.
  Future<int> balance();
}
