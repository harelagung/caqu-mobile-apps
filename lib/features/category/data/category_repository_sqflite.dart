import 'package:caqu/core/db/app_database.dart';
import 'package:caqu/features/category/domain/category.dart';
import 'package:caqu/features/category/domain/category_repository.dart';

const _table = 'kategori';
const _transaksi = 'transaksi';

class CategoryRepositorySqflite implements CategoryRepository {
  CategoryRepositorySqflite(this._appDatabase);

  final AppDatabase _appDatabase;

  @override
  Future<List<Category>> getAll() async {
    final db = await _appDatabase.database;
    final rows = await db.query(_table, orderBy: 'nama COLLATE NOCASE ASC');
    return rows.map(Category.fromDb).toList();
  }

  @override
  Future<Category?> getById(int id) async {
    final db = await _appDatabase.database;
    final rows = await db.query(_table, where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : Category.fromDb(rows.first);
  }

  @override
  Future<int> insert(Category category) async {
    final db = await _appDatabase.database;
    return db.insert(_table, category.toDb());
  }

  @override
  Future<void> update(Category category) async {
    final db = await _appDatabase.database;
    await db.update(_table, category.toDb(), where: 'id = ?', whereArgs: [category.id]);
  }

  @override
  Future<bool> nameExists(String nama, {int excludingId = 0}) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      _table,
      columns: ['id'],
      where: 'nama = ? AND id != ?',
      whereArgs: [nama, excludingId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  @override
  Future<int> countTransactions(int categoryId) async {
    final db = await _appDatabase.database;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM $_transaksi WHERE kategori_id = ?',
      [categoryId],
    );
    return rows.first['c']! as int;
  }

  @override
  Future<void> delete(int id) async {
    final db = await _appDatabase.database;
    await db.delete(_table, where: 'id = ?', whereArgs: [id]);
  }
}
