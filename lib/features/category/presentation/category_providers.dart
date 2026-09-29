import 'package:caqu/core/db/database_providers.dart';
import 'package:caqu/features/category/data/category_repository_sqflite.dart';
import 'package:caqu/features/category/domain/category.dart';
import 'package:caqu/features/category/domain/category_repository.dart';
import 'package:caqu/features/transaction/presentation/transaction_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final categoryRepositoryProvider = Provider<CategoryRepository>(
  (ref) => CategoryRepositorySqflite(ref.watch(appDatabaseProvider)),
);

final categoryListProvider = FutureProvider<List<Category>>(
  (ref) => ref.watch(categoryRepositoryProvider).getAll(),
  retry: (count, error) => null,
);

/// Look up one category from the list already in memory. A sheet or form that needs a single
/// category should not fire a second query for something the list has already loaded.
final categoryByIdProvider = Provider.family<Category?, int>((ref, id) {
  final categories = ref.watch(categoryListProvider).value;
  if (categories == null) return null;
  for (final category in categories) {
    if (category.id == id) return category;
  }
  return null;
});

/// Transaction count per category id, for the list's per-row count.
///
/// One query per category, issued together rather than in sequence: eight round trips awaited one
/// after another is the difference between a list that appears and a list that trickles. Separate
/// from the list itself so a save that only changes a name does not also refetch the rows, and so
/// a delete that changes only a count does not rebuild the names.
///
/// [transactionListProvider] is watched so a deleted or added transaction moves the count. Without
/// it a row keeps claiming a total for a transaction that is no longer there.
final categoryCountsProvider = FutureProvider<Map<int, int>>((ref) async {
  ref.watch(transactionListProvider);
  final categories = await ref.watch(categoryListProvider.future);
  final repo = ref.read(categoryRepositoryProvider);
  final counts = await Future.wait([
    for (final category in categories) repo.countTransactions(category.id),
  ]);
  return {for (var i = 0; i < categories.length; i++) categories[i].id: counts[i]};
}, retry: (count, error) => null);
