import 'package:caqu/core/db/app_database.dart';
import 'package:caqu/features/transaction/data/transaction_repository_sqflite.dart';
import 'package:caqu/features/transaction/domain/transaction.dart';
import 'package:caqu/features/transaction/domain/transaction_filter.dart';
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

  group('Q_LIST filtering', () {
    test('search matches the title, case-insensitively', () async {
      await add(judul: 'Kopi susu', nominal: 1000, tipe: TransactionType.expense);
      await add(judul: 'Nasi goreng', nominal: 2000, tipe: TransactionType.expense);

      final rows = await transactions.list(const TransactionFilter(search: 'kopi'));

      expect(rows.map((r) => r.judul).toList(), ['Kopi susu']);
    });

    test('search also matches the note', () async {
      await add(
        judul: 'Belanja',
        nominal: 1000,
        tipe: TransactionType.expense,
        catatan: 'beli KOPI bubuk',
      );

      final rows = await transactions.list(const TransactionFilter(search: 'KOPI'));

      expect(rows, hasLength(1));
    });

    test('a percent sign in the search text is a literal, not a wildcard', () async {
      await add(judul: 'Diskon 50%', nominal: 1000, tipe: TransactionType.expense);
      await add(judul: 'Diskon 20%', nominal: 2000, tipe: TransactionType.expense);

      final rows = await transactions.list(const TransactionFilter(search: '50%'));

      expect(rows.map((r) => r.judul).toList(), ['Diskon 50%']);
    });

    test('search and category intersect rather than union', () async {
      final makanan = await kategoriIdOf('Makanan');
      await add(
        judul: 'Kopi susu',
        nominal: 1000,
        tipe: TransactionType.expense,
        kategoriId: makanan,
      );
      await add(
        judul: 'KopiDerm',
        nominal: 2000,
        tipe: TransactionType.expense,
        kategoriId: await kategoriIdOf('Belanja'),
      );
      await add(
        judul: 'Nasi',
        nominal: 3000,
        tipe: TransactionType.expense,
        kategoriId: makanan,
      );

      final rows = await transactions.list(
        TransactionFilter(search: 'kopi', kategoriId: makanan),
      );

      expect(rows.map((r) => r.judul).toList(), ['Kopi susu']);
    });

    test('uncategorised transactions are never dropped from the list', () async {
      await add(judul: 'Tanpa kategori', nominal: 1000, tipe: TransactionType.expense);

      final rows = await transactions.list(const TransactionFilter());

      expect(rows.map((r) => r.judul), contains('Tanpa kategori'));
      expect(rows.single.kategoriNama, isNull);
    });

    test('a type filter narrows to one direction', () async {
      await add(judul: 'masuk', nominal: 1000, tipe: TransactionType.income);
      await add(judul: 'keluar', nominal: 2000, tipe: TransactionType.expense);

      final rows = await transactions.list(
        const TransactionFilter(tipe: TransactionType.income),
      );

      expect(rows.map((r) => r.judul).toList(), ['masuk']);
    });

    test('an empty search term does not filter anything out', () async {
      await add(judul: 'a', nominal: 1000, tipe: TransactionType.expense);

      final rows = await transactions.list(const TransactionFilter(search: '   '));

      expect(rows, hasLength(1));
    });

    test('hasActiveConstraints ignores the period baseline', () {
      final baseline = TransactionFilter.forPeriod(
        TransactionPeriod.bulanIni,
        now: DateTime(2026, 9, 27),
      );
      expect(baseline.hasActiveConstraints, isFalse);
      expect(baseline.copyWith(search: 'kopi').hasActiveConstraints, isTrue);
    });
  });

  group('Q_LIST sorting', () {
    Future<void> seedSortRows() async {
      final makanan = await kategoriIdOf('Makanan');
      await add(
        judul: 'lama besar',
        nominal: 90000,
        tipe: TransactionType.expense,
        kategoriId: makanan,
        tanggal: DateTime(2026, 9, 1),
      );
      await add(
        judul: 'baru kecil',
        nominal: 5000,
        tipe: TransactionType.expense,
        kategoriId: makanan,
        tanggal: DateTime(2026, 9, 20),
      );
      await add(
        judul: 'tengah besar',
        nominal: 50000,
        tipe: TransactionType.expense,
        kategoriId: makanan,
        tanggal: DateTime(2026, 9, 10),
      );
    }

    test('newest first is the default', () async {
      await seedSortRows();
      final rows = await transactions.list(const TransactionFilter());
      expect(rows.map((r) => r.judul).toList(), [
        'baru kecil',
        'tengah besar',
        'lama besar',
      ]);
    });

    test('oldest first', () async {
      await seedSortRows();
      final rows = await transactions.list(
        const TransactionFilter(sort: TransactionSort.terlama),
      );
      expect(rows.map((r) => r.judul).toList(), [
        'lama besar',
        'tengah besar',
        'baru kecil',
      ]);
    });

    test('largest amount first', () async {
      await seedSortRows();
      final rows = await transactions.list(
        const TransactionFilter(sort: TransactionSort.terbesar),
      );
      expect(rows.map((r) => r.judul).toList(), [
        'lama besar',
        'tengah besar',
        'baru kecil',
      ]);
    });

    test('smallest amount first', () async {
      await seedSortRows();
      final rows = await transactions.list(
        const TransactionFilter(sort: TransactionSort.terkecil),
      );
      expect(rows.map((r) => r.judul).toList(), [
        'baru kecil',
        'tengah besar',
        'lama besar',
      ]);
    });
  });

  group('Q_RECENT', () {
    test('returns the newest rows, capped at the limit', () async {
      await add(
        judul: 'lama',
        nominal: 1000,
        tipe: TransactionType.expense,
        tanggal: DateTime(2026, 9, 1),
      );
      await add(
        judul: 'tengah',
        nominal: 2000,
        tipe: TransactionType.expense,
        tanggal: DateTime(2026, 9, 10),
      );
      await add(
        judul: 'baru',
        nominal: 3000,
        tipe: TransactionType.expense,
        tanggal: DateTime(2026, 9, 20),
      );

      final rows = await transactions.recent(limit: 2);

      expect(rows.map((r) => r.judul).toList(), ['baru', 'tengah']);
    });
  });

  group('TransactionType', () {
    test('maps the two stored values', () {
      expect(TransactionType.fromStored('expense'), TransactionType.expense);
      expect(TransactionType.fromStored('income'), TransactionType.income);
    });

    test('an unrecognised stored value becomes unknown, not a throw', () {
      expect(TransactionType.fromStored('transfer'), TransactionType.unknown);
    });

    // A row handed straight to fromDb, bypassing the CHECK on the table. The constraint makes
    // this unreachable through the database, but fromDb is a pure function over a map and must not
    // throw on a row it did not produce.
    test('a row carrying an unrecognised tipe reads as unknown, not a throw', () {
      final row = <String, Object?>{
        'id': 1,
        'judul': 'aneh',
        'nominal': 5000,
        'tipe': 'transfer',
        'kategori_id': null,
        'kategori_nama': null,
        'kategori_icon_code': null,
        'kategori_color_value': null,
        'dompet_id': null,
        'tanggal': 0,
        'catatan': null,
        'created_at': 0,
      };

      final transaction = Transaction.fromDb(row);

      expect(transaction.tipe, TransactionType.unknown);
      expect(transaction.judul, 'aneh');
      expect(transaction.nominal, 5000);
    });

    test('unknown cannot be written back', () {
      final transaction = Transaction(
        id: 0,
        judul: 'x',
        nominal: 1,
        tipe: TransactionType.unknown,
        tanggal: 0,
        createdAt: 0,
      );
      expect(transaction.toDb, throwsStateError);
    });
  });
}
