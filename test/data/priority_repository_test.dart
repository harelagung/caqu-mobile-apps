import 'package:caqu/core/db/app_database.dart';
import 'package:caqu/features/priority/data/priority_repository_sqflite.dart';
import 'package:caqu/features/priority/domain/priority_repository.dart';
import 'package:caqu/features/priority/domain/saw_criterion.dart';
import 'package:caqu/features/transaction/data/transaction_repository_sqflite.dart';
import 'package:caqu/features/transaction/domain/transaction.dart';
import 'package:caqu/features/transaction/domain/transaction_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/in_memory_db.dart';

void main() {
  late AppDatabase appDatabase;
  late PriorityRepository priority;
  late TransactionRepository transactions;

  setUp(() async {
    appDatabase = await openTestDatabaseWithoutSamples();
    priority = PriorityRepositorySqflite(appDatabase);
    transactions = TransactionRepositorySqflite(appDatabase);
  });

  tearDown(() => appDatabase.close());

  final now = DateTime.now();
  final current = DateTime(now.year, now.month, 10);
  final previous = DateTime(now.year, now.month - 1, 10);

  Future<void> addExpense(
    String judul,
    int nominal, {
    int? kategoriId,
    required DateTime tanggal,
  }) async {
    await insertTransaksi(
      appDatabase,
      transactions,
      judul: judul,
      nominal: nominal,
      tipe: TransactionType.expense,
      kategoriId: kategoriId,
      tanggal: tanggal,
    );
  }

  group('current month', () {
    test('groups by category and keeps the frequency and necessity', () async {
      final makanan = await findKategoriId(appDatabase, 'Makanan');
      final hiburan = await findKategoriId(appDatabase, 'Hiburan');
      await addExpense('makan 1', 100000, kategoriId: makanan, tanggal: current);
      await addExpense('makan 2', 50000, kategoriId: makanan, tanggal: current);
      await addExpense('hiburan', 30000, kategoriId: hiburan, tanggal: current);
      await addExpense('tanpa kategori', 20000, tanggal: current);

      final data = await priority.forMonth(current);

      expect(data.totalExpense, 200000);
      expect(data.results, hasLength(3));
      expect(data.isEmpty, isFalse);

      final byName = {for (final result in data.results) result.alternative.name: result};
      expect(byName['Makanan']!.alternative.expense, 150000);
      expect(byName['Makanan']!.alternative.frequency, 2);
      expect(byName['Makanan']!.alternative.necessity, 5);
      expect(byName['Makanan']!.raw[SawCriterion.share], closeTo(0.75, 1e-9));
      expect(byName['Hiburan']!.alternative.necessity, 2);
      expect(byName['Hiburan']!.raw[SawCriterion.share], closeTo(0.15, 1e-9));

      final uncategorised = byName['Tanpa Kategori']!;
      expect(uncategorised.alternative.iconCode, 0);
      expect(uncategorised.alternative.colorValue, 0);
      expect(uncategorised.alternative.necessity, 3);
      expect(uncategorised.raw[SawCriterion.share], closeTo(0.1, 1e-9));
    });

    test('income does not become an alternative', () async {
      final makanan = await findKategoriId(appDatabase, 'Makanan');
      await insertTransaksi(
        appDatabase,
        transactions,
        judul: 'gaji',
        nominal: 5000000,
        tipe: TransactionType.income,
        tanggal: current,
      );
      await addExpense('makan', 100000, kategoriId: makanan, tanggal: current);

      final data = await priority.forMonth(current);
      expect(data.totalExpense, 100000);
      expect(data.results, hasLength(1));
      expect(data.results.single.alternative.name, 'Makanan');
    });
  });

  group('previous month', () {
    test('fills C2 and the display total, and drops a previous-only category', () async {
      final makanan = await findKategoriId(appDatabase, 'Makanan');
      final tagihan = await findKategoriId(appDatabase, 'Tagihan');
      final transport = await findKategoriId(appDatabase, 'Transport');
      await addExpense('makan', 150000, kategoriId: makanan, tanggal: current);
      await addExpense('makan lalu', 100000, kategoriId: makanan, tanggal: previous);
      await addExpense('tagihan lalu', 40000, kategoriId: tagihan, tanggal: previous);
      await addExpense('transport', 20000, kategoriId: transport, tanggal: current);
      await addExpense('transport lalu', 50000, kategoriId: transport, tanggal: previous);

      final data = await priority.forMonth(current);

      expect(data.totalExpense, 170000);
      expect(data.previousTotalExpense, 190000);
      expect(data.hasPreviousMonthData, isTrue);
      expect(data.results, hasLength(2));

      final byName = {for (final result in data.results) result.alternative.name: result};
      expect(byName['Makanan']!.alternative.increase, 50000);
      expect(byName['Makanan']!.raw[SawCriterion.increase], 50000);
      expect(byName['Transport']!.alternative.increase, 0);
      expect(byName.containsKey('Tagihan'), isFalse);
    });

    test('matches an uncategorised row on a null category id', () async {
      await addExpense('tanpa kategori', 20000, tanggal: current);
      await addExpense('tanpa kategori lalu', 15000, tanggal: previous);

      final data = await priority.forMonth(current);
      final result = data.results.single;
      expect(result.alternative.name, 'Tanpa Kategori');
      expect(result.alternative.previousExpense, 15000);
      expect(result.alternative.increase, 5000);
      expect(data.previousTotalExpense, 15000);
    });

    test('a zero previous month leaves C2 at zero', () async {
      final makanan = await findKategoriId(appDatabase, 'Makanan');
      await addExpense('makan', 100000, kategoriId: makanan, tanggal: current);

      final data = await priority.forMonth(current);
      expect(data.hasPreviousMonthData, isFalse);
      expect(data.previousTotalExpense, 0);
      expect(data.results.single.alternative.previousExpense, isNull);
      expect(data.results.single.raw[SawCriterion.increase], 0);
      expect(data.results.single.normalised[SawCriterion.increase], 0);
    });

    test('the month range is half-open at the start', () async {
      final makanan = await findKategoriId(appDatabase, 'Makanan');
      final start = DateTime(current.year, current.month);
      await addExpense(
        'detik terakhir bulan lalu',
        10000,
        kategoriId: makanan,
        tanggal: start.subtract(const Duration(milliseconds: 1)),
      );
      await addExpense('awal bulan', 20000, kategoriId: makanan, tanggal: start);

      final data = await priority.forMonth(current);
      expect(data.totalExpense, 20000);
      expect(data.previousTotalExpense, 10000);
    });
  });

  group('empty period', () {
    test('returns no alternatives and no totals', () async {
      final data = await priority.forMonth(DateTime(2020, 1));

      expect(data.isEmpty, isTrue);
      expect(data.totalExpense, 0);
      expect(data.previousTotalExpense, 0);
      expect(data.hasPreviousMonthData, isFalse);
      expect(data.results, isEmpty);
    });
  });

  group('fresh install', () {
    test('the default database has no ranking and no previous month', () async {
      final data = await priority.forMonth(DateTime.now());

      expect(data.isEmpty, isTrue);
      expect(data.results, isEmpty);
      expect(data.hasPreviousMonthData, isFalse);
    });

    test('the demo three months produce a ranking with a real C2', () async {
      final demo = await openTestDatabase(withSamples: true);
      addTearDown(() => demo.close());
      final demoPriority = PriorityRepositorySqflite(demo);

      final data = await demoPriority.forMonth(DateTime.now());

      expect(data.results.length, greaterThanOrEqualTo(6));
      expect(data.hasPreviousMonthData, isTrue);
      expect(
        data.results.any((result) => result.raw[SawCriterion.increase]! > 0),
        isTrue,
      );
    });

    test('the demo data ranks the expected categories and scores', () async {
      final demo = await openTestDatabase(withSamples: true);
      addTearDown(() => demo.close());
      final demoPriority = PriorityRepositorySqflite(demo);

      final data = await demoPriority.forMonth(DateTime.now());

      const expected = <(String, double)>[
        ('Tagihan', 0.6068),
        ('Makanan', 0.6056),
        ('Tempat Tinggal', 0.3662),
        ('Transport', 0.3644),
        ('Hiburan', 0.3465),
        ('Belanja', 0.3171),
        ('Kesehatan', 0.2732),
        ('Cicilan', 0.2590),
        ('Kebutuhan Keluarga', 0.2514),
        ('Lainnya', 0.2209),
        ('Pendidikan', 0.2062),
      ];

      expect(data.results.map((result) => result.alternative.name).toList(), [
        for (final row in expected) row.$1,
      ]);
      for (var index = 0; index < expected.length; index++) {
        expect(
          data.results[index].score,
          closeTo(expected[index].$2, 1e-4),
          reason: '${expected[index].$1} score must not drift from the report',
        );
      }
    });
  });
}
