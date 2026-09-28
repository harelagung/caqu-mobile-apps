import 'transaction.dart';
import 'transaction_filter.dart';

/// Pure Dart. The sqflite implementation lives in `../data/`.
abstract interface class TransactionRepository {
  /// Q_LIST in `DATABASE.md` §5.1. Category and type compose with the period, not with each other.
  Future<List<Transaction>> list(TransactionFilter filter);

  Future<Transaction?> getById(int id);

  Future<int> insert(Transaction transaction);

  Future<void> update(Transaction transaction);

  /// One DELETE. Re-inserting the snapshot with its original id is what puts an undone row back
  /// in place, so [restore] must not be used for anything else.
  Future<void> delete(int id);

  Future<void> restore(Transaction transaction);
}
