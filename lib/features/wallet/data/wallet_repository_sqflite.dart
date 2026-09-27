import 'package:caqu/core/db/app_database.dart';
import 'package:caqu/features/wallet/domain/wallet.dart';
import 'package:caqu/features/wallet/domain/wallet_repository.dart';

const _table = 'dompet';

class WalletRepositorySqflite implements WalletRepository {
  WalletRepositorySqflite(this._appDatabase);

  final AppDatabase _appDatabase;

  @override
  Future<List<Wallet>> getAll() async {
    final db = await _appDatabase.database;
    final rows = await db.query(_table, orderBy: 'id ASC');
    return rows.map(Wallet.fromDb).toList();
  }

  @override
  Future<Wallet?> getById(int id) async {
    final db = await _appDatabase.database;
    final rows = await db.query(_table, where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : Wallet.fromDb(rows.first);
  }
}
