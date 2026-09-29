import 'package:caqu/core/db/app_database.dart';
import 'package:caqu/features/transaction/data/transaction_repository_sqflite.dart';
import 'package:caqu/features/transaction/domain/transaction.dart';
import 'package:caqu/features/transaction/domain/transaction_repository.dart';
import 'package:caqu/features/wallet/data/wallet_repository_sqflite.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/in_memory_db.dart';

/// Q_WALLET_BALANCES and Q_UNATTACHED, against real SQL. The arithmetic is one conditional sum
/// and a grouping, which is exactly the kind of thing that reads correct and runs wrong.
void main() {
  late AppDatabase appDatabase;
  late WalletRepositorySqflite wallets;
  late TransactionRepository transactions;

  setUp(() async {
    // No sample rows and no seeded wallet: these assert absolute figures and whole lists, and a
    // seeded wallet attached to nothing would sit in both.
    appDatabase = await openTestDatabaseWithoutSamples();
    await (await appDatabase.database).delete('dompet');
    wallets = WalletRepositorySqflite(appDatabase);
    transactions = TransactionRepositorySqflite(appDatabase);
  });

  tearDown(() => appDatabase.close());

  Future<void> spend(
    int walletId,
    int nominal, {
    TransactionType tipe = TransactionType.expense,
  }) => insertTransaksi(
    appDatabase,
    transactions,
    judul: 'x',
    nominal: nominal,
    tipe: tipe,
    dompetId: walletId,
  );

  test('a new wallet reads zero, not the stored column and not null', () async {
    await wallets.insert('Dompet Utama');

    final rows = await wallets.getAll();
    expect(rows, hasLength(1));
    expect(rows.single.saldo, 0);
    expect(rows.single.nama, 'Dompet Utama');

    final raw = await (await appDatabase.database).query('dompet', columns: ['saldo']);
    expect(
      raw.single['saldo'],
      0,
      reason: 'the column keeps its default and is read by nobody',
    );
  });

  test('each wallet carries only its own transactions', () async {
    final emergency = await wallets.insert('Dana darurat');
    final daily = await wallets.insert('Dompet harian');

    await spend(daily, 28000);
    await spend(daily, 100000);
    await spend(emergency, 1500000, tipe: TransactionType.income);
    await spend(emergency, 42000);

    final rows = await wallets.getAll();
    expect(rows.map((r) => r.nama), ['Dana darurat', 'Dompet harian']);
    expect(rows.first.saldo, 1500000 - 42000);
    expect(
      rows.last.saldo,
      -128000,
      reason: 'spending more than a wallet holds is negative, not zero',
    );
  });

  test(
    'a wallet with no transactions is still a row, because that is why it was created',
    () async {
      await wallets.insert('Dana darurat');

      final rows = await wallets.getAll();
      expect(rows, hasLength(1));
      expect(rows.single.saldo, 0);
    },
  );

  test('unattached money is counted once, by nobody in particular', () async {
    final walletId = await wallets.insert('Dompet harian');
    await spend(walletId, 50000);
    await insertTransaksi(
      appDatabase,
      transactions,
      judul: 'dari sebelum ada dompet',
      nominal: 200000,
      tipe: TransactionType.income,
    );

    expect(await wallets.unattachedBalance(), 200000);
    expect(
      (await wallets.getAll()).single.saldo,
      -50000,
      reason: 'a row in no wallet is not spread across the wallets that do exist',
    );
  });

  test('deleting a wallet detaches its transactions instead of taking them', () async {
    final walletId = await wallets.insert('Salah ketik');
    await spend(walletId, 75000);

    expect(await wallets.countTransactions(walletId), 1);
    await wallets.delete(walletId);

    expect(await wallets.getAll(), isEmpty);
    expect(await wallets.countTransactions(walletId), 0);
    expect(
      await wallets.unattachedBalance(),
      -75000,
      reason: 'the money moved, it did not vanish',
    );
    final survivors = await (await appDatabase.database).query('transaksi');
    expect(survivors, hasLength(1));
    expect(survivors.single['dompet_id'], isNull);
  });

  test('renaming writes the name and nothing else', () async {
    final id = await wallets.insert('Dnad');
    await spend(id, 1000);

    await wallets.update(id, 'Dana darurat');

    final rows = await wallets.getAll();
    expect(rows.single.nama, 'Dana darurat');
    expect(rows.single.saldo, -1000, reason: 'the name is the only writable field');
  });

  test('two wallets may share a name, because the column is not unique', () async {
    await wallets.insert('Dompet Utama');
    await wallets.insert('Dompet Utama');

    final rows = await wallets.getAll();
    expect(rows, hasLength(2));
    expect(rows.first.id, isNot(rows.last.id));
  });
}
