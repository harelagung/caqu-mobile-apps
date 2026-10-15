import 'package:caqu/core/db/app_database.dart';
import 'package:caqu/features/transaction/domain/deleted_transaction.dart';
import 'package:caqu/features/transaction/domain/transaction.dart';
import 'package:caqu/features/transaction/domain/transaction_filter.dart';
import 'package:caqu/features/transaction/domain/transaction_item.dart';
import 'package:caqu/features/transaction/domain/transaction_repository.dart';

const _transaksi = 'transaksi';
const _transaksiItem = 'transaksi_item';

const _selectColumns = '''
t.id, t.judul, t.nominal, t.tipe, t.kategori_id, t.dompet_id,
t.tanggal, t.catatan, t.created_at,
k.nama AS kategori_nama,
k.icon_code AS kategori_icon_code,
k.color_value AS kategori_color_value,
d.nama AS dompet_nama''';

const _fromJoined =
    '''
FROM $_transaksi t
LEFT JOIN kategori k ON k.id = t.kategori_id
LEFT JOIN dompet   d ON d.id = t.dompet_id''';

class TransactionRepositorySqflite implements TransactionRepository {
  TransactionRepositorySqflite(this._appDatabase);

  final AppDatabase _appDatabase;

  @override
  Future<List<Transaction>> list(TransactionFilter filter) async {
    final db = await _appDatabase.database;
    final where = <String>[];
    final args = <Object?>[];

    if (filter.kategoriId != null) {
      where.add('t.kategori_id = ?');
      args.add(filter.kategoriId);
    }
    if (filter.tipe != null && filter.tipe != TransactionType.unknown) {
      where.add('t.tipe = ?');
      args.add(filter.tipe!.storedValue);
    }
    if (filter.from != null) {
      where.add('t.tanggal >= ?');
      args.add(filter.from!.millisecondsSinceEpoch);
    }
    if (filter.to != null) {
      where.add('t.tanggal < ?');
      args.add(filter.to!.millisecondsSinceEpoch);
    }

    final rows = await db.rawQuery('''
      SELECT $_selectColumns
      $_fromJoined
      ${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}'}
      ORDER BY ${_orderBy(filter.sort)}
      ''', args);
    return rows.map(Transaction.fromDb).toList();
  }

  @override
  Future<Transaction?> getById(int id) async {
    final db = await _appDatabase.database;
    final rows = await db.rawQuery(
      '''
      SELECT $_selectColumns
      $_fromJoined
      WHERE t.id = ?
      LIMIT 1
      ''',
      [id],
    );
    return rows.isEmpty ? null : Transaction.fromDb(rows.first);
  }

  @override
  Future<int> insert(Transaction transaction) async {
    final db = await _appDatabase.database;
    return db.transaction((txn) async => txn.insert(_transaksi, transaction.toDb()));
  }

  @override
  Future<int> insertWithItems(
    Transaction transaction,
    List<TransactionItem> items,
  ) async {
    final db = await _appDatabase.database;
    return db.transaction((txn) async {
      final id = await txn.insert(_transaksi, transaction.toDb());
      for (final item in items) {
        await txn.insert(_transaksiItem, item.toDb(id));
      }
      return id;
    });
  }

  @override
  Future<List<TransactionItem>> itemsFor(int transaksiId) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      _transaksiItem,
      where: 'transaksi_id = ?',
      whereArgs: [transaksiId],
      orderBy: 'id ASC',
    );
    return rows.map(TransactionItem.fromDb).toList();
  }

  @override
  Future<void> update(Transaction transaction) async {
    final db = await _appDatabase.database;
    await db.update(
      _transaksi,
      transaction.toDb(),
      where: 'id = ?',
      whereArgs: [transaction.id],
    );
  }

  @override
  Future<void> delete(int id) async {
    final db = await _appDatabase.database;
    await db.delete(_transaksi, where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> restore(DeletedTransaction snapshot) async {
    final db = await _appDatabase.database;
    await db.transaction((txn) async {
      await txn.insert(_transaksi, snapshot.transaction.toDb());
      for (final item in snapshot.items) {
        await txn.insert(_transaksiItem, item.toDb(snapshot.transaction.id));
      }
    });
  }

  static String _orderBy(TransactionSort sort) => switch (sort) {
    TransactionSort.terbaru => 't.tanggal DESC, t.created_at DESC',
    TransactionSort.terlama => 't.tanggal ASC, t.created_at ASC',
    TransactionSort.terbesar => 't.nominal DESC, t.tanggal DESC',
    TransactionSort.terkecil => 't.nominal ASC, t.tanggal DESC',
  };
}
