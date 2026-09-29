import 'package:caqu/core/db/app_database.dart';
import 'package:caqu/core/utils/date_format.dart';
import 'package:caqu/features/transaction/domain/transaction.dart';
import 'package:caqu/features/transaction/domain/transaction_repository.dart';
// sqflite_common exports its own Transaction; ours is the one these tests are about.
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;

/// In-memory SQLite, so the data tests run real SQL and real constraints instead of a mock that
/// agrees with whatever the code assumes. One per test, so cases cannot contaminate each other.
///
/// [factory] exists for widget tests, which run inside a fake-async zone: the default FFI factory
/// executes SQLite in a background isolate and waits for a reply over a real port, which never
/// arrives while the test's clock is frozen. `databaseFactoryFfiNoIsolate` runs the same SQL on
/// this isolate, so the futures complete on the microtask queue `pump` already drains.
Future<AppDatabase> openTestDatabase({DatabaseFactory? factory}) async {
  sqfliteFfiInit();
  return AppDatabase(
    databaseFactoryOverride: factory ?? databaseFactoryFfi,
    pathOverride: inMemoryDatabasePath,
  );
}

/// `onCreate` seeds 12 sample transactions. The categories are wanted; the sample rows are not,
/// because these tests assert absolute totals.
Future<AppDatabase> openTestDatabaseWithoutSamples({DatabaseFactory? factory}) async {
  final appDatabase = await openTestDatabase(factory: factory);
  final db = await appDatabase.database;
  await db.delete('transaksi');
  return appDatabase;
}

Future<int> findKategoriId(AppDatabase appDatabase, String nama) async {
  final db = await appDatabase.database;
  final rows = await db.query('kategori', where: 'nama = ?', whereArgs: [nama]);
  return rows.first['id']! as int;
}

/// Inserts straight into the table rather than through the repository, so a test can plant a row
/// the write path would refuse to create. Defaults to the first of the current month, which is the
/// start of the range every data test queries.
Future<Transaction> insertTransaksi(
  AppDatabase appDatabase,
  TransactionRepository transactions, {
  required String judul,
  required int nominal,
  required TransactionType tipe,
  int? kategoriId,
  int? dompetId,
  String? catatan,
  DateTime? tanggal,
}) async {
  final db = await appDatabase.database;
  final id = await db.insert('transaksi', {
    'judul': judul,
    'nominal': nominal,
    'tipe': tipe.storedValue,
    'kategori_id': kategoriId,
    'dompet_id': dompetId,
    'tanggal': (tanggal ?? monthStart(DateTime.now())).millisecondsSinceEpoch,
    'catatan': catatan,
    'created_at': DateTime.now().millisecondsSinceEpoch,
  });
  return (await transactions.getById(id))!;
}
