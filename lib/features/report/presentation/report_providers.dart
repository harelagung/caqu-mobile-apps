import 'package:caqu/core/db/database_providers.dart';
import 'package:caqu/features/category/presentation/category_providers.dart';
import 'package:caqu/features/report/data/report_repository_sqflite.dart';
import 'package:caqu/features/report/domain/category_breakdown.dart';
import 'package:caqu/features/report/domain/report_repository.dart';
import 'package:caqu/features/transaction/domain/monthly_summary.dart';
import 'package:caqu/features/transaction/presentation/transaction_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final reportRepositoryProvider = Provider<ReportRepository>(
  (ref) => ReportRepositorySqflite(ref.watch(appDatabaseProvider)),
);

/// Q_BREAKDOWN over whatever period the shared filter holds. Read from the same filter as the
/// list, so the report describes the rows on screen and not a different month.
///
/// The category list is a dependency too. Renaming a category or deleting one changes what each
/// row says without touching a single transaction, so a report that only watched the filter would
/// keep showing the old names and the deleted ones until the app was restarted.
///
/// [transactionListProvider] is watched for the same reason and not for its rows: it is the one
/// reader every write path already goes through, so watching it is what makes a delete — from the
/// list or from the detail screen, undone or not — reach these totals without each call site
/// remembering to invalidate them.
final categoryBreakdownProvider = FutureProvider<List<CategoryBreakdown>>((ref) {
  ref.watch(categoryListProvider);
  ref.watch(transactionListProvider);
  final filter = ref.watch(transactionFilterProvider);
  return ref
      .watch(reportRepositoryProvider)
      .categoryBreakdown(
        from: filter.from ?? DateTime(1970),
        to: filter.to ?? DateTime(2100),
      );
}, retry: (count, error) => null);

/// Q_SUMMARY over the same shared period. Lives here rather than beside the list because the
/// query is a report query; the alternative is the two provider files importing each other.
///
/// Watches [transactionListProvider] for the same reason as the breakdown: the list is the write
/// path, and a total that does not depend on it keeps showing a deleted row's amount until the
/// app restarts.
final monthlySummaryProvider = FutureProvider<MonthlySummary>((ref) {
  ref.watch(transactionListProvider);
  final filter = ref.watch(transactionFilterProvider);
  return ref
      .watch(reportRepositoryProvider)
      .monthlySummary(
        from: filter.from ?? DateTime(1970),
        to: filter.to ?? DateTime(2100),
      );
}, retry: (count, error) => null);
