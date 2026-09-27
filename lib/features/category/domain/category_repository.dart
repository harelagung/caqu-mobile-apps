import 'category.dart';

/// Pure Dart. The sqflite implementation lives in `../data/`.
abstract interface class CategoryRepository {
  Future<List<Category>> getAll();

  Future<Category?> getById(int id);

  Future<int> insert(Category category);

  Future<void> update(Category category);

  /// Whether another category already uses this name, ignoring case. The column is
  /// `COLLATE NOCASE UNIQUE` so the database and the form enforce the same rule; checking first
  /// turns a constraint violation into "Kategori sudah ada" on the field the user is looking at.
  Future<bool> nameExists(String nama, {int excludingId = 0});

  /// Feeds the delete confirmation. Cached counts go stale, and a dialog that understates the
  /// number of records it is about to detach is worse than one extra query.
  Future<int> countTransactions(int categoryId);

  /// Issues one DELETE and nothing else. Detaching the transactions is the schema's
  /// `ON DELETE SET NULL`, not this method's job — see `DATABASE.md` §3.
  Future<void> delete(int id);
}
