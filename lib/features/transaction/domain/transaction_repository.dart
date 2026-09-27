import 'transaction.dart';
import 'transaction_filter.dart';

/// Pure Dart. The sqflite implementation lives in `../data/`.
abstract interface class TransactionRepository {
  /// Q_LIST in `DATABASE.md` §5.1. The filter composes: a search term plus a category returns
  /// the intersection, not the union.
  Future<List<Transaction>> list(TransactionFilter filter);

  /// Q_RECENT. Fixed at three, ordered newest first.
  Future<List<Transaction>> recent({int limit = 3});

  Future<Transaction?> getById(int id);

  Future<int> insert(Transaction transaction);

  Future<void> update(Transaction transaction);

  /// One DELETE. Re-inserting the snapshot with its original id is what puts an undone row back
  /// in place, so [restore] must not be used for anything else.
  Future<void> delete(int id);

  Future<void> restore(Transaction transaction);

  /// Whether any of the twelve rows from `core/db/seed_data.dart` is still in the table, so Home
  /// can say "Data contoh" instead of leaving a first-run viewer unable to tell sample rows from
  /// their own. Matched on `judul` rather than a marker column: v1 has no schema flag to spare
  /// for it, and a user who names their own row "Kopi susu" only mislabels their own row.
  Future<bool> hasSeededSamples();
}
