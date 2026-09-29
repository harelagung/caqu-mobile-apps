import 'package:caqu/core/db/app_database.dart';
import 'package:caqu/features/wallet/domain/wallet.dart';
import 'package:caqu/features/wallet/domain/wallet_repository.dart';

const _table = 'dompet';
const _transaksi = 'transaksi';

/// Aliased `saldo` is the summed figure, not the `dompet.saldo` column. Selecting the column
/// under that name too would put two different balances in one row for `Wallet.fromDb` to choose
/// between. See `DATABASE.md` §3.
const _walletBalances =
    '''
SELECT d.id, d.nama, d.created_at,
       COALESCE(SUM(CASE WHEN t.tipe = 'income' THEN t.nominal ELSE -t.nominal END), 0) AS saldo
FROM $_table d
LEFT JOIN $_transaksi t ON t.dompet_id = d.id
GROUP BY d.id
ORDER BY d.id''';

class WalletRepositorySqflite implements WalletRepository {
  WalletRepositorySqflite(this._appDatabase);

  final AppDatabase _appDatabase;

  @override
  Future<List<Wallet>> getAll() async {
    final db = await _appDatabase.database;
    final rows = await db.rawQuery(_walletBalances);
    return rows.map(Wallet.fromDb).toList();
  }

  @override
  Future<int> insert(String nama) async {
    final db = await _appDatabase.database;
    // `saldo` is left at its DEFAULT. The column is written once and read nowhere, and writing
    // the current total into it would be the second source of truth `DATABASE.md` §3 rules out.
    return db.transaction(
      (txn) => txn.insert(_table, {
        'nama': nama,
        'created_at': DateTime.now().millisecondsSinceEpoch,
      }),
    );
  }

  @override
  Future<void> update(int id, String nama) async {
    final db = await _appDatabase.database;
    await db.update(_table, {'nama': nama}, where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<int> countTransactions(int walletId) async {
    final db = await _appDatabase.database;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM $_transaksi WHERE dompet_id = ?',
      [walletId],
    );
    return rows.first['c']! as int;
  }

  @override
  Future<int> unattachedBalance() async {
    final db = await _appDatabase.database;
    final rows = await db.rawQuery('''
      SELECT COALESCE(SUM(CASE WHEN tipe = 'income' THEN nominal ELSE -nominal END), 0) AS balance
      FROM $_transaksi
      WHERE dompet_id IS NULL''');
    return rows.first['balance']! as int;
  }

  @override
  Future<void> delete(int id) async {
    final db = await _appDatabase.database;
    await db.delete(_table, where: 'id = ?', whereArgs: [id]);
  }
}
