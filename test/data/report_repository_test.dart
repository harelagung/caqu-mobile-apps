import 'package:caqu/core/db/app_database.dart';
import 'package:caqu/core/utils/date_format.dart';
import 'package:caqu/features/report/data/report_repository_sqflite.dart';
import 'package:caqu/features/report/domain/report_repository.dart';
import 'package:caqu/features/transaction/data/transaction_repository_sqflite.dart';
import 'package:caqu/features/transaction/domain/transaction.dart';
import 'package:caqu/features/transaction/domain/transaction_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/in_memory_db.dart';

/// The three report queries in `DATABASE.md` 5.3 to 5.5. They read the `transaksi` table, so the
/// seeding helper needs a transaction repository even though nothing here calls it.
void main() {
  late AppDatabase appDatabase;
  late ReportRepository reports;
  late TransactionRepository transactions;
  late DateTime from;
  late DateTime to;

  setUp(() async {
    final now = DateTime.now();
    from = monthStart(now);
    to = monthEndExclusive(now);
    appDatabase = await openTestDatabaseWithoutSamples();
    reports = ReportRepositorySqflite(appDatabase);
    transactions = TransactionRepositorySqflite(appDatabase);
  });

  tearDown(() => appDatabase.close());

  Future<int> kategoriIdOf(String nama) => findKategoriId(appDatabase, nama);

  Future<int> dompetIdOf(String nama) async {
    final db = await appDatabase.database;
    final rows = await db.query('dompet', where: 'nama = ?', whereArgs: [nama]);
    return rows.first['id']! as int;
  }

  Future<int> addWallet(String nama) async {
    final db = await appDatabase.database;
    return db.insert('dompet', {
      'nama': nama,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<Transaction> add({
    required String judul,
    required int nominal,
    required TransactionType tipe,
    int? kategoriId,
    int? dompetId,
    DateTime? tanggal,
  }) => insertTransaksi(
    appDatabase,
    transactions,
    judul: judul,
    nominal: nominal,
    tipe: tipe,
    kategoriId: kategoriId,
    dompetId: dompetId,
    tanggal: tanggal,
  );

  group('Q_SUMMARY', () {
    test('totals income and expense separately for the period', () async {
      await add(judul: 'a', nominal: 10000, tipe: TransactionType.expense);
      await add(judul: 'b', nominal: 40000, tipe: TransactionType.income);

      final summary = await reports.monthlySummary(from: from, to: to);

      expect(summary.totalExpense, 10000);
      expect(summary.totalIncome, 40000);
      expect(summary.net, 30000);
    });

    test('an empty period yields zeros, not nulls', () async {
      final summary = await reports.monthlySummary(
        from: DateTime(1999, 1, 1),
        to: DateTime(1999, 2, 1),
      );

      expect(summary.totalExpense, 0);
      expect(summary.totalIncome, 0);
      expect(summary.net, 0);
      expect(summary.isEmpty, isTrue);
    });

    test('the range is half-open, so the end instant is excluded', () async {
      await add(
        judul: 'tepat di batas',
        nominal: 5000,
        tipe: TransactionType.expense,
        tanggal: to,
      );

      final summary = await reports.monthlySummary(from: from, to: to);

      expect(summary.totalExpense, 0, reason: 'tanggal == to must be outside the range');
    });

    test('the start instant is inside the range', () async {
      await add(
        judul: 'tepat di awal',
        nominal: 5000,
        tipe: TransactionType.expense,
        tanggal: from,
      );

      final summary = await reports.monthlySummary(from: from, to: to);

      expect(summary.totalExpense, 5000);
    });

    test('the last millisecond before the range is outside it', () async {
      await add(
        judul: 'seperseratus milidetik',
        nominal: 5000,
        tipe: TransactionType.expense,
        tanggal: to.subtract(const Duration(milliseconds: 1)),
      );

      final summary = await reports.monthlySummary(
        from: from,
        to: to.subtract(const Duration(milliseconds: 1)),
      );

      expect(summary.totalExpense, 0);
    });

    test('a one millisecond range still counts the row inside it', () async {
      await add(
        judul: 'satu milidetik',
        nominal: 7000,
        tipe: TransactionType.expense,
        tanggal: from,
      );

      final summary = await reports.monthlySummary(
        from: from,
        to: from.add(const Duration(milliseconds: 1)),
      );

      expect(summary.totalExpense, 7000);
    });
  });

  group('Q_BALANCE', () {
    test('is income minus expense across everything, not one period', () async {
      await add(
        judul: 'lama',
        nominal: 1000,
        tipe: TransactionType.expense,
        tanggal: DateTime(1999, 5, 1),
      );
      await add(judul: 'baru', nominal: 9000, tipe: TransactionType.income);
      await add(judul: 'baru2', nominal: 4000, tipe: TransactionType.expense);

      // 9000 in, 5000 out, and the 1999 expense is counted because a balance is not date-scoped.
      expect(await reports.balance(), 4000);
    });

    test('can be negative', () async {
      await add(judul: 'utang', nominal: 7000, tipe: TransactionType.expense);
      expect(await reports.balance(), -7000);
    });

    test('is zero for an empty database', () async {
      expect(await reports.balance(), 0);
    });
  });

  group('Q_BREAKDOWN', () {
    test('groups by category, largest first', () async {
      final makanan = await kategoriIdOf('Makanan');
      final belanja = await kategoriIdOf('Belanja');
      await add(
        judul: 'a',
        nominal: 10000,
        tipe: TransactionType.expense,
        kategoriId: makanan,
      );
      await add(
        judul: 'b',
        nominal: 90000,
        tipe: TransactionType.expense,
        kategoriId: belanja,
      );
      await add(
        judul: 'c',
        nominal: 20000,
        tipe: TransactionType.expense,
        kategoriId: makanan,
      );

      final rows = await reports.categoryBreakdown(from: from, to: to);

      expect(rows.map((r) => r.nama).toList(), ['Belanja', 'Makanan']);
      expect(rows.map((r) => r.total).toList(), [90000, 30000]);
    });

    test('keeps uncategorised transactions as their own row', () async {
      await add(judul: 'tanpa kategori', nominal: 15000, tipe: TransactionType.expense);

      final rows = await reports.categoryBreakdown(from: from, to: to);

      expect(rows, hasLength(1));
      expect(rows.single.nama, 'Tanpa Kategori');
      expect(rows.single.isUncategorised, isTrue);
    });

    test('ignores income', () async {
      final makanan = await kategoriIdOf('Makanan');
      await add(
        judul: 'gaji',
        nominal: 5000000,
        tipe: TransactionType.income,
        kategoriId: makanan,
      );
      await add(
        judul: 'makan',
        nominal: 20000,
        tipe: TransactionType.expense,
        kategoriId: makanan,
      );

      final rows = await reports.categoryBreakdown(from: from, to: to);

      expect(rows, hasLength(1));
      expect(rows.single.total, 20000);
    });

    test('row totals sum to the period total expense', () async {
      final makanan = await kategoriIdOf('Makanan');
      final belanja = await kategoriIdOf('Belanja');
      await add(
        judul: 'a',
        nominal: 10000,
        tipe: TransactionType.expense,
        kategoriId: makanan,
      );
      await add(
        judul: 'b',
        nominal: 25000,
        tipe: TransactionType.expense,
        kategoriId: belanja,
      );
      await add(judul: 'c', nominal: 3000, tipe: TransactionType.expense);

      final summary = await reports.monthlySummary(from: from, to: to);
      final rows = await reports.categoryBreakdown(from: from, to: to);

      expect(rows.fold<int>(0, (sum, r) => sum + r.total), summary.totalExpense);
    });

    test('shares sum to one', () async {
      final makanan = await kategoriIdOf('Makanan');
      final belanja = await kategoriIdOf('Belanja');
      await add(
        judul: 'a',
        nominal: 10000,
        tipe: TransactionType.expense,
        kategoriId: makanan,
      );
      await add(
        judul: 'b',
        nominal: 30000,
        tipe: TransactionType.expense,
        kategoriId: belanja,
      );

      final rows = await reports.categoryBreakdown(from: from, to: to);
      final grand = rows.fold<int>(0, (sum, r) => sum + r.total);
      final share = rows.fold<double>(0, (sum, r) => sum + r.shareOf(grand));

      expect(share, closeTo(1.0, 1e-9));
    });

    test('an empty period has no rows, so there is no division by zero', () async {
      final rows = await reports.categoryBreakdown(
        from: DateTime(1999, 1, 1),
        to: DateTime(1999, 2, 1),
      );
      expect(rows, isEmpty);
    });
  });

  group('Q_INCOME_BY_WALLET', () {
    test('groups income per wallet, largest first', () async {
      final utama = await dompetIdOf('Dompet Utama');
      final tabungan = await addWallet('Tabungan');
      await add(
        judul: 'gaji',
        nominal: 5000000,
        tipe: TransactionType.income,
        dompetId: utama,
      );
      await add(
        judul: 'bonus',
        nominal: 1000000,
        tipe: TransactionType.income,
        dompetId: tabungan,
      );
      await add(
        judul: 'bunga',
        nominal: 500000,
        tipe: TransactionType.income,
        dompetId: utama,
      );

      final rows = await reports.incomeByWallet(from: from, to: to);

      expect(rows.map((r) => r.nama).toList(), ['Dompet Utama', 'Tabungan']);
      expect(rows.map((r) => r.total).toList(), [5500000, 1000000]);
    });

    test('keeps income with no wallet as its own row', () async {
      await add(
        judul: 'pemasukan tanpa dompet',
        nominal: 30000,
        tipe: TransactionType.income,
      );

      final rows = await reports.incomeByWallet(from: from, to: to);

      expect(rows, hasLength(1));
      expect(rows.single.nama, 'Tanpa dompet');
      expect(rows.single.isUnassigned, isTrue);
    });

    test('ignores expenses', () async {
      final utama = await dompetIdOf('Dompet Utama');
      await add(
        judul: 'belanja',
        nominal: 50000,
        tipe: TransactionType.expense,
        dompetId: utama,
      );
      await add(
        judul: 'gaji',
        nominal: 5000000,
        tipe: TransactionType.income,
        dompetId: utama,
      );

      final rows = await reports.incomeByWallet(from: from, to: to);

      expect(rows, hasLength(1));
      expect(rows.single.total, 5000000);
    });

    test('the end instant is outside the range', () async {
      final utama = await dompetIdOf('Dompet Utama');
      await add(
        judul: 'tepat di batas',
        nominal: 5000,
        tipe: TransactionType.income,
        dompetId: utama,
        tanggal: to,
      );

      final rows = await reports.incomeByWallet(from: from, to: to);

      expect(rows, isEmpty);
    });
  });
}
