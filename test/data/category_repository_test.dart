import 'package:caqu/core/db/app_database.dart';
import 'package:caqu/core/db/seed_data.dart';
import 'package:caqu/features/category/data/category_repository_sqflite.dart';
import 'package:caqu/features/category/domain/category.dart';
import 'package:caqu/features/category/domain/category_repository.dart';
import 'package:caqu/features/transaction/data/transaction_repository_sqflite.dart';
import 'package:caqu/features/transaction/domain/transaction.dart';
import 'package:caqu/features/transaction/domain/transaction_filter.dart';
import 'package:caqu/features/transaction/domain/transaction_repository.dart';
import 'package:flutter_test/flutter_test.dart';
// sqflite_common exports its own Transaction; ours is the one this test is about.
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;

import '../support/in_memory_db.dart';

/// The category repository, plus the one schema promise only a real database can prove: deleting a
/// category leaves its transactions alone with a null `kategori_id`. A mock that agrees with
/// whatever the code assumes would happily "prove" the opposite.
void main() {
  late AppDatabase appDatabase;
  late CategoryRepository categories;
  late TransactionRepository transactions;

  setUp(() async {
    appDatabase = await openTestDatabaseWithoutSamples();
    categories = CategoryRepositorySqflite(appDatabase);
    transactions = TransactionRepositorySqflite(appDatabase);
  });

  tearDown(() => appDatabase.close());

  Future<Transaction> add({required String judul, int? kategoriId}) => insertTransaksi(
    appDatabase,
    transactions,
    judul: judul,
    nominal: 1000,
    tipe: TransactionType.expense,
    kategoriId: kategoriId,
  );

  group('getAll', () {
    test('returns every seeded category', () async {
      final rows = await categories.getAll();
      expect(rows, hasLength(seedCategories.length));
    });

    test('sorted by name, not by id', () async {
      final rows = await categories.getAll();
      final names = rows.map((r) => r.nama).toList();
      expect(
        names,
        orderedEquals(
          [...names]..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase())),
        ),
      );
      expect(names.first, 'Belanja');
    });
  });

  group('getById', () {
    test('finds an existing id', () async {
      final id = await findKategoriId(appDatabase, 'Makanan');
      expect((await categories.getById(id))?.nama, 'Makanan');
    });

    test('is null for an id that is not there', () async {
      expect(await categories.getById(9999), isNull);
    });
  });

  group('insert', () {
    test('returns the new id and the row reads back', () async {
      final id = await categories.insert(
        const Category(
          id: 0,
          nama: 'Olahraga',
          iconCode: 1,
          colorValue: 0xFF123456,
          createdAt: 0,
        ),
      );

      expect(id, greaterThan(0));
      expect((await categories.getById(id))?.nama, 'Olahraga');
    });

    test('a duplicate name is refused by the constraint, not by the form', () async {
      await categories.insert(
        const Category(
          id: 0,
          nama: 'Olahraga',
          iconCode: 1,
          colorValue: 0xFF123456,
          createdAt: 0,
        ),
      );

      expect(
        () => categories.insert(
          const Category(
            id: 0,
            nama: 'Olahraga',
            iconCode: 2,
            colorValue: 0xFF654321,
            createdAt: 0,
          ),
        ),
        throwsA(isA<DatabaseException>()),
      );
    });
  });

  group('nameExists', () {
    test('ignores case, because the column is COLLATE NOCASE UNIQUE', () async {
      expect(await categories.nameExists('makanan'), isTrue);
      expect(await categories.nameExists('MAKANAN'), isTrue);
    });

    test('excludingId lets a category keep its own name', () async {
      final id = await findKategoriId(appDatabase, 'Makanan');
      expect(await categories.nameExists('Makanan', excludingId: id), isFalse);
    });

    test('is false for a name nobody uses', () async {
      expect(await categories.nameExists('Olahraga'), isFalse);
    });
  });

  group('update', () {
    test('changes the name and keeps the id', () async {
      final id = await findKategoriId(appDatabase, 'Makanan');
      final before = (await categories.getById(id))!;

      await categories.update(before.copyWith(nama: 'Kuliner'));

      final after = (await categories.getById(id))!;
      expect(after.nama, 'Kuliner');
      expect(after.id, id);
      expect(
        after.createdAt,
        before.createdAt,
        reason: 'update must not touch created_at',
      );
    });

    test(
      'renaming to a name already in use hits the same constraint as insert',
      () async {
        final id = await findKategoriId(appDatabase, 'Makanan');
        final before = (await categories.getById(id))!;

        expect(
          () => categories.update(before.copyWith(nama: 'Transport')),
          throwsA(isA<DatabaseException>()),
        );
      },
    );
  });

  group('countTransactions', () {
    test('counts only the rows linked to that category', () async {
      final makanan = await findKategoriId(appDatabase, 'Makanan');
      await add(judul: 'a', kategoriId: makanan);
      await add(judul: 'b', kategoriId: makanan);
      await add(judul: 'c');

      expect(await categories.countTransactions(makanan), 2);
    });

    test('is zero, not null, for a category nothing uses', () async {
      final id = await findKategoriId(appDatabase, 'Hiburan');
      expect(await categories.countTransactions(id), 0);
    });
  });

  group('delete — the ON DELETE SET NULL promise', () {
    test('leaves the transactions in place with a null kategori_id', () async {
      final makanan = await findKategoriId(appDatabase, 'Makanan');
      final row = await add(judul: 'Kopi susu', kategoriId: makanan);
      expect((await transactions.getById(row.id))?.kategoriNama, 'Makanan');

      await categories.delete(makanan);

      final after = await transactions.getById(row.id);
      expect(
        after,
        isNotNull,
        reason: 'deleting a category must not delete its transactions',
      );
      expect(after!.kategoriId, isNull);
      expect(after.kategoriNama, isNull);
      expect(after.judul, 'Kopi susu');
    });

    test('is one DELETE and nothing else: no transaction row is removed', () async {
      final makanan = await findKategoriId(appDatabase, 'Makanan');
      await add(judul: 'a', kategoriId: makanan);
      await add(judul: 'b', kategoriId: makanan);
      await add(judul: 'c', kategoriId: makanan);

      await categories.delete(makanan);

      final db = await appDatabase.database;
      final rows = await db.rawQuery('SELECT COUNT(*) AS c FROM transaksi');
      expect(rows.first['c'], 3);
    });

    test('the detached rows still show up in the list, uncategorised', () async {
      final makanan = await findKategoriId(appDatabase, 'Makanan');
      await add(judul: 'a', kategoriId: makanan);
      await add(judul: 'b');

      await categories.delete(makanan);

      final rows = await transactions.list(const TransactionFilter());
      expect(rows.map((r) => r.judul).toSet(), {'a', 'b'});
    });

    test('the category itself is gone', () async {
      final makanan = await findKategoriId(appDatabase, 'Makanan');
      await categories.delete(makanan);
      expect(await categories.getById(makanan), isNull);
    });
  });
}
