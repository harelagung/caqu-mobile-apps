import 'package:caqu/core/db/database_providers.dart';
import 'package:caqu/features/transaction/data/transaction_repository_sqflite.dart';
import 'package:caqu/features/transaction/domain/deleted_transaction.dart';
import 'package:caqu/features/transaction/domain/transaction.dart';
import 'package:caqu/features/transaction/domain/transaction_filter.dart';
import 'package:caqu/features/transaction/domain/transaction_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final transactionRepositoryProvider = Provider<TransactionRepository>(
  (ref) => TransactionRepositorySqflite(ref.watch(appDatabaseProvider)),
);

/// The one filter state. The period chip, the summary card, and the list all read this.
final transactionFilterProvider =
    NotifierProvider<TransactionFilterNotifier, TransactionFilter>(
      TransactionFilterNotifier.new,
    );

class TransactionFilterNotifier extends Notifier<TransactionFilter> {
  @override
  TransactionFilter build() => TransactionFilter.forPeriod(TransactionPeriod.bulanIni);

  void setPeriod(TransactionPeriod period) {
    final range = TransactionFilter.forPeriod(period);
    state = TransactionFilter(
      kategoriId: state.kategoriId,
      tipe: state.tipe,
      from: range.from,
      to: range.to,
      sort: state.sort,
    );
  }

  void setCategory(int? kategoriId) =>
      state = state.copyWith(kategoriId: kategoriId, clearCategory: kategoriId == null);

  void setType(TransactionType? tipe) =>
      state = state.copyWith(tipe: tipe, clearType: tipe == null);

  void setSort(TransactionSort sort) => state = state.copyWith(sort: sort);

  /// Drops the category and the type, keeping the period and the sort. The period is not a
  /// constraint the user clears — a list always has one — so the reset chip does not touch it.
  void clearConstraints() => state = state.cleared(category: true, type: true);

  /// Replaces the whole filter. The sheets return one and the applied value is the new truth;
  /// merging here would let a sheet's "Semua" fail to clear a narrower previous value.
  void replace(TransactionFilter filter) => state = filter;
}

/// Q_LIST. An [AsyncNotifier] rather than a `FutureProvider` because a swipe-deletes a row without
/// re-querying, and a `FutureProvider` has nowhere to put that.
///
/// This provider is also the app's signal that the `transaksi` table changed: the summary, the
/// report breakdown, the balance and the category counts all `ref.watch` it, so a write that
/// lands here moves every total. A write path that bypasses it — or a reader that skips the
/// watch — leaves a number on screen that the database no longer supports.
final transactionListProvider =
    AsyncNotifierProvider<TransactionListNotifier, List<Transaction>>(
      TransactionListNotifier.new,
      retry: (count, error) => null,
    );

class TransactionListNotifier extends AsyncNotifier<List<Transaction>> {
  @override
  Future<List<Transaction>> build() {
    final filter = ref.watch(transactionFilterProvider);
    return ref.watch(transactionRepositoryProvider).list(filter);
  }

  /// Deletes, then drops the row from [state]. The order matters: a write that throws leaves the
  /// list untouched, whereas removing first and hoping the write lands shows a row as deleted
  /// when it is not.
  ///
  /// Returns the snapshot undo restores, or null when the delete failed. The snapshot carries
  /// the item rows, taken before the delete: `ON DELETE CASCADE` leaves nothing to re-attach
  /// afterwards. The caller keeps it — this notifier does not retain it, because a
  /// notifier that remembers the last delete is a notifier holding a deleted row alive.
  Future<DeletedTransaction?> softDelete(Transaction snapshot) async {
    final repository = ref.read(transactionRepositoryProvider);
    final items = await AsyncValue.guard(() => repository.itemsFor(snapshot.id));
    if (items.hasError || !ref.mounted) return null;
    final failure = await AsyncValue.guard(() => repository.delete(snapshot.id));
    if (failure.hasError || !ref.mounted) return null;
    final current = state.value;
    if (current != null) {
      state = AsyncData(current.where((row) => row.id != snapshot.id).toList());
    }
    return DeletedTransaction(transaction: snapshot, items: items.value ?? const []);
  }

  /// Re-inserts the original row, id included, which is what puts it back in its old position
  /// rather than at the end. `AUTOINCREMENT` is what makes that id available again.
  Future<bool> restore(DeletedTransaction snapshot) async {
    final failure = await AsyncValue.guard(
      () => ref.read(transactionRepositoryProvider).restore(snapshot),
    );
    if (failure.hasError || !ref.mounted) return false;
    state = AsyncData(
      await ref
          .read(transactionRepositoryProvider)
          .list(ref.read(transactionFilterProvider)),
    );
    return true;
  }
}
