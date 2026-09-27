import 'package:caqu/core/db/database_providers.dart';
import 'package:caqu/features/transaction/data/transaction_repository_sqflite.dart';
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

  void setSearch(String term) =>
      state = state.copyWith(search: term, clearSearch: term.trim().isEmpty);

  void setPeriod(TransactionPeriod period) {
    final range = TransactionFilter.forPeriod(period);
    state = TransactionFilter(
      search: state.search,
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

  /// Drops the search term and the category, keeping the period and the sort. The period is not
  /// a constraint the user clears — a list always has one — so the reset chip does not touch it.
  void clearConstraints() =>
      state = state.cleared(search: true, category: true, type: true);

  /// Replaces the whole filter. The sheets return one and the applied value is the new truth;
  /// merging here would let a sheet's "Semua" fail to clear a narrower previous value.
  void replace(TransactionFilter filter) => state = filter;
}

/// Q_LIST. An [AsyncNotifier] rather than a `FutureProvider` because a swipe-deletes a row without
/// re-querying, and a `FutureProvider` has nowhere to put that.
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
  /// The caller keeps the snapshot it passed in. This notifier does not retain it, because a
  /// notifier that remembers the last delete is a notifier holding a deleted row alive.
  Future<bool> softDelete(Transaction snapshot) async {
    final failure = await AsyncValue.guard(
      () => ref.read(transactionRepositoryProvider).delete(snapshot.id),
    );
    if (failure.hasError || !ref.mounted) return false;
    final current = state.value;
    if (current != null) {
      state = AsyncData(current.where((row) => row.id != snapshot.id).toList());
    }
    _invalidateDerived();
    return true;
  }

  /// Re-inserts the original row, id included, which is what puts it back in its old position
  /// rather than at the end. `AUTOINCREMENT` is what makes that id available again.
  Future<bool> restore(Transaction snapshot) async {
    final failure = await AsyncValue.guard(
      () => ref.read(transactionRepositoryProvider).restore(snapshot),
    );
    if (failure.hasError || !ref.mounted) return false;
    _invalidateDerived();
    state = AsyncData(
      await ref
          .read(transactionRepositoryProvider)
          .list(ref.read(transactionFilterProvider)),
    );
    return true;
  }

  void _invalidateDerived() {
    ref.invalidate(recentTransactionsProvider);
    ref.invalidate(hasSampleDataProvider);
  }
}

/// Q_RECENT — the three newest rows, newest first. Home only.
final recentTransactionsProvider = FutureProvider<List<Transaction>>(
  (ref) => ref.watch(transactionRepositoryProvider).recent(),
  retry: (count, error) => null,
);

final hasSampleDataProvider = FutureProvider<bool>(
  (ref) => ref.watch(transactionRepositoryProvider).hasSeededSamples(),
  retry: (count, error) => null,
);
