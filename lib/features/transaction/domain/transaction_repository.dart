import 'deleted_transaction.dart';
import 'transaction.dart';
import 'transaction_filter.dart';
import 'transaction_item.dart';

/// Pure Dart. The sqflite implementation lives in `../data/`.
abstract interface class TransactionRepository {
  /// Q_LIST in `DATABASE.md` §5.1. Category and type compose with the period, not with each other.
  Future<List<Transaction>> list(TransactionFilter filter);

  Future<Transaction?> getById(int id);

  Future<int> insert(Transaction transaction);

  /// One transaction: the row, then its item rows. Items of an edit are never rewritten
  /// here — the form has no item section in edit mode — so there is no update sibling.
  Future<int> insertWithItems(Transaction transaction, List<TransactionItem> items);

  /// Q_ITEMS in `DATABASE.md` §5.9, in write order.
  Future<List<TransactionItem>> itemsFor(int transaksiId);

  Future<void> update(Transaction transaction);

  /// One DELETE. The items go with it via `ON DELETE CASCADE`; the caller snapshots them
  /// first when undo must be possible. Re-inserting the snapshot with its original id is
  /// what puts an undone row back in place, so [restore] must not be used for anything else.
  Future<void> delete(int id);

  Future<void> restore(DeletedTransaction snapshot);
}
