import 'package:caqu/core/db/app_database.dart';
import 'package:caqu/core/utils/date_format.dart';
import 'package:caqu/features/transaction/data/transaction_repository_sqflite.dart';
import 'package:caqu/features/transaction/domain/transaction.dart';
import 'package:caqu/features/transaction/domain/transaction_filter.dart';
import 'package:caqu/features/transaction/domain/deleted_transaction.dart';
import 'package:caqu/features/transaction/domain/transaction_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/in_memory_db.dart';

void main() {
  late AppDatabase appDatabase;
  late TransactionRepository transactions;
  late DateTime from;
  late DateTime to;

  setUp(() async {
    final now = DateTime.now();
    from = monthStart(now);
    to = monthEndExclusive(now);
    appDatabase = await openTestDatabaseWithoutSamples();
    transactions = TransactionRepositorySqflite(appDatabase);
  });

  tearDown(() => appDatabase.close());

  Future<int> kategoriIdOf(String nama) => findKategoriId(appDatabase, nama);

  Future<Transaction> add({
    required String judul,
    required int nominal,
    required TransactionType tipe,
    int? kategoriId,
    String? catatan,
    DateTime? tanggal,
  }) => insertTransaksi(
    appDatabase,
    transactions,
    judul: judul,
    nominal: nominal,
    tipe: tipe,
    kategoriId: kategoriId,
    catatan: catatan,
    tanggal: tanggal,
  );

  group('delete', () {
    test('removes the row', () async {
      final row = await add(judul: 'Kopi', nominal: 15000, tipe: TransactionType.expense);
      await transactions.delete(row.id);
      expect(await transactions.getById(row.id), isNull);
    });

    test('deleting an id that is not there is not an error', () async {
      await expectLater(transactions.delete(9999), completes);
    });
  });

  group('undo', () {
    test('restores the original id, not a new one', () async {
      final row = await add(judul: 'Kopi', nominal: 15000, tipe: TransactionType.expense);
      final snapshot = await transactions.getById(row.id);
      await transactions.delete(row.id);
      await transactions.restore(DeletedTransaction(transaction: snapshot!));

      final restored = await transactions.getById(row.id);
      expect(restored, isNotNull);
      expect(restored!.id, row.id);
    });

    test('restores every field, the category id included', () async {
      final kategoriId = await kategoriIdOf('Makanan');
      final row = await add(
        judul: 'Nasi goreng',
        nominal: 22000,
        tipe: TransactionType.expense,
        kategoriId: kategoriId,
        catatan: 'Warung Bu Imas',
      );
      final snapshot = await transactions.getById(row.id);
      await transactions.delete(row.id);
      await transactions.restore(DeletedTransaction(transaction: snapshot!));
      final restored = (await transactions.getById(row.id))!;

      expect(restored.judul, 'Nasi goreng');
      expect(restored.nominal, 22000);
      expect(restored.tipe, TransactionType.expense);
      expect(restored.kategoriId, kategoriId);
      expect(restored.kategoriNama, 'Makanan');
      expect(restored.catatan, 'Warung Bu Imas');
      expect(restored.tanggal, row.tanggal);
      expect(restored.createdAt, row.createdAt);
    });

    test('restores into the original position, not at the end', () async {
      final older = await add(
        judul: 'Lama',
        nominal: 1000,
        tipe: TransactionType.expense,
        tanggal: from,
      );
      await add(
        judul: 'Tengah',
        nominal: 1000,
        tipe: TransactionType.expense,
        tanggal: from.add(const Duration(days: 1)),
      );
      final newest = await add(
        judul: 'Baru',
        nominal: 1000,
        tipe: TransactionType.expense,
        tanggal: from.add(const Duration(days: 2)),
      );

      final before = await transactions.list(TransactionFilter(from: from, to: to));
      expect(before.map((r) => r.judul), ['Baru', 'Tengah', 'Lama']);

      final snapshot = await transactions.getById(newest.id);
      await transactions.delete(newest.id);
      await transactions.restore(DeletedTransaction(transaction: snapshot!));

      final after = await transactions.list(TransactionFilter(from: from, to: to));
      expect(after.map((r) => r.judul), ['Baru', 'Tengah', 'Lama']);
      expect(after.first.id, newest.id);
      expect(older.id, isNot(newest.id));
    });

    test('a restored row is counted in the totals again', () async {
      final row = await add(judul: 'Kopi', nominal: 15000, tipe: TransactionType.expense);
      final snapshot = await transactions.getById(row.id);

      Future<int> count() async =>
          (await transactions.list(TransactionFilter(from: from, to: to))).length;

      expect(await count(), 1);
      await transactions.delete(row.id);
      expect(await count(), 0);
      await transactions.restore(DeletedTransaction(transaction: snapshot!));
      expect(await count(), 1);
    });
  });
}
