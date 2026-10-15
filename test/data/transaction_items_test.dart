import 'package:caqu/core/db/app_database.dart';
import 'package:caqu/features/transaction/data/transaction_repository_sqflite.dart';
import 'package:caqu/features/transaction/domain/deleted_transaction.dart';
import 'package:caqu/features/transaction/domain/transaction.dart';
import 'package:caqu/features/transaction/domain/transaction_item.dart';
import 'package:caqu/features/transaction/domain/transaction_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/in_memory_db.dart';

void main() {
  late AppDatabase appDatabase;
  late TransactionRepository transactions;

  setUp(() async {
    appDatabase = await openTestDatabaseWithoutSamples();
    transactions = TransactionRepositorySqflite(appDatabase);
  });

  tearDown(() => appDatabase.close());

  Transaction draft(String judul) => Transaction(
    id: 0,
    judul: judul,
    nominal: 15000,
    tipe: TransactionType.expense,
    tanggal: DateTime.now().millisecondsSinceEpoch,
    createdAt: DateTime.now().millisecondsSinceEpoch,
  );

  const items = [
    TransactionItem(nama: 'Indomie', qty: 2, harga: 3500),
    TransactionItem(nama: 'Teh', qty: 1, harga: 5000),
  ];

  group('items', () {
    test('insertWithItems stores the rows and itemsFor reads them in order', () async {
      final id = await transactions.insertWithItems(draft('Kopi'), items);

      final read = await transactions.itemsFor(id);
      expect(read.map((item) => item.nama), ['Indomie', 'Teh']);
      expect(read.every((item) => item.transaksiId == id), isTrue);
    });

    test('itemsFor is empty for a row without items', () async {
      final id = await transactions.insert(draft('Kopi'));

      expect(await transactions.itemsFor(id), isEmpty);
    });

    test('deleting the transaction cascades to its items', () async {
      final id = await transactions.insertWithItems(draft('Kopi'), items);
      await transactions.delete(id);

      expect(await transactions.itemsFor(id), isEmpty);
    });

    test('restore brings the items back with the row', () async {
      final id = await transactions.insertWithItems(draft('Kopi'), items);
      final snapshot = DeletedTransaction(
        transaction: (await transactions.getById(id))!,
        items: await transactions.itemsFor(id),
      );
      await transactions.delete(id);
      expect(await transactions.itemsFor(id), isEmpty);

      await transactions.restore(snapshot);

      final restored = await transactions.itemsFor(id);
      expect(restored.map((item) => item.nama), ['Indomie', 'Teh']);
      expect(TransactionItem.sum(restored), 12000);
    });

    test('update leaves unrelated items alone', () async {
      final id = await transactions.insertWithItems(draft('Kopi'), items);
      final row = (await transactions.getById(id))!;
      await transactions.update(row.copyWith(judul: 'Kopi susu'));

      expect((await transactions.itemsFor(id)).length, 2);
    });
  });
}
