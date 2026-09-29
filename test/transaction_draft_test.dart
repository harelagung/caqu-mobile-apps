import 'package:caqu/features/transaction/domain/transaction.dart';
import 'package:caqu/features/transaction/domain/transaction_draft.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('parseNominal', () {
    test('reads plain digits as rupiah', () {
      expect(parseNominal('45000'), 45000);
      expect(parseNominal('7'), 7);
    });

    test(
      'strips separators, because a paste of a formatted figure is still a figure',
      () {
        expect(parseNominal('45.000'), 45000);
        expect(parseNominal('Rp 1.500.000'), 1500000);
        expect(parseNominal('  45 000 '), 45000);
      },
    );

    test('rejects anything that is not a positive amount', () {
      expect(parseNominal(''), isNull);
      expect(parseNominal('   '), isNull);
      expect(parseNominal('0'), isNull);
      expect(parseNominal('000'), isNull);
      expect(parseNominal('Rp'), isNull);
    });

    test('a pasted comma is dropped rather than read as a decimal point', () {
      // Rupiah has no minor unit here, so "45,5" cannot mean 45.5. The digits concatenate.
      expect(parseNominal('45,5'), 455);
    });
  });

  group('validate', () {
    final today = DateTime(2026, 3, 15);

    test('a complete draft passes', () {
      const draft = TransactionDraft(judul: 'Kopi', nominal: '15000');
      final result = draft.validate(now: today);
      expect(result.isValid, isTrue);
      expect(result.nominal, isNull);
      expect(result.judul, isNull);
      expect(result.tanggal, isNull);
    });

    test('an empty amount is the nominal error, not a silent zero', () {
      const draft = TransactionDraft(judul: 'Kopi', nominal: '');
      expect(draft.validate(now: today).nominal, 'Nominal harus lebih dari 0');
    });

    test('a zero amount is the same error as an empty one', () {
      const draft = TransactionDraft(judul: 'Kopi', nominal: '0');
      expect(draft.validate(now: today).nominal, 'Nominal harus lebih dari 0');
    });

    test('a whitespace-only title fails on the trimmed value', () {
      const draft = TransactionDraft(judul: '   ', nominal: '15000');
      expect(draft.validate(now: today).judul, 'Judul wajib diisi');
    });

    test('today is allowed but tomorrow is not', () {
      const base = TransactionDraft(judul: 'Kopi', nominal: '15000');
      expect(base.copyWith(tanggal: today).validate(now: today).tanggal, isNull);
      expect(
        base.copyWith(tanggal: DateTime(2026, 3, 16)).validate(now: today).tanggal,
        'Tanggal tidak bisa di masa depan',
      );
    });

    test('a time later today is still today', () {
      final draft = TransactionDraft(
        judul: 'Kopi',
        nominal: '15000',
        tanggal: DateTime(2026, 3, 15, 23, 59),
      );
      expect(draft.validate(now: today).tanggal, isNull);
    });
  });

  group('toTransaction', () {
    final now = DateTime(2026, 3, 15, 9, 30);

    test('trims the title and stores local calendar midnight', () {
      const draft = TransactionDraft(
        judul: '  Kopi susu  ',
        nominal: '18000',
        tanggal: null,
      );
      final row = draft
          .copyWith(tanggal: DateTime(2026, 3, 14, 22, 10))
          .toTransaction(id: 0, createdAt: 123, now: now);
      expect(row.judul, 'Kopi susu');
      expect(row.nominal, 18000);
      expect(row.tipe, TransactionType.expense);
      expect(DateTime.fromMillisecondsSinceEpoch(row.tanggal), DateTime(2026, 3, 14));
    });

    test('a blank note is stored as null, not as an empty string', () {
      const draft = TransactionDraft(judul: 'Kopi', nominal: '18000', catatan: '   ');
      final row = draft.toTransaction(id: 0, createdAt: 1, now: now);
      expect(row.catatan, isNull);
    });

    test('a missing date defaults to today rather than the epoch', () {
      const draft = TransactionDraft(judul: 'Kopi', nominal: '18000');
      final row = draft.toTransaction(id: 0, createdAt: 1, now: now);
      expect(DateTime.fromMillisecondsSinceEpoch(row.tanggal), DateTime(2026, 3, 15));
    });

    test('id 0 inserts and a real id updates, from the same draft', () {
      const draft = TransactionDraft(judul: 'Kopi', nominal: '18000');
      expect(draft.toTransaction(id: 0, createdAt: 1, now: now).id, 0);
      expect(draft.toTransaction(id: 42, createdAt: 1, now: now).id, 42);
    });

    test('refuses an unvalidated draft rather than writing a bad row', () {
      const draft = TransactionDraft(judul: '', nominal: '0');
      expect(
        () => draft.toTransaction(id: 0, createdAt: 1, now: now),
        throwsArgumentError,
      );
    });

    test('carries the wallet through to the row', () {
      const draft = TransactionDraft(judul: 'Kopi', nominal: '18000', dompetId: 4);
      expect(draft.toTransaction(id: 0, createdAt: 1, now: now).dompetId, 4);
    });
  });

  group('from', () {
    test('an existing row pre-fills every field', () {
      final source = Transaction(
        id: 7,
        judul: 'Bensin',
        nominal: 50000,
        tipe: TransactionType.expense,
        tanggal: DateTime(2026, 3, 2).millisecondsSinceEpoch,
        createdAt: 999,
        kategoriId: 3,
        catatan: 'Pertamax',
      );
      final draft = TransactionDraft.from(source);
      expect(draft.judul, 'Bensin');
      expect(draft.nominal, '50000');
      expect(draft.tipe, TransactionType.expense);
      expect(draft.kategoriId, 3);
      expect(draft.catatan, 'Pertamax');
      expect(draft.tanggal, DateTime(2026, 3, 2));
    });

    test('a row without a category round-trips as no category', () {
      final source = Transaction(
        id: 8,
        judul: 'Tanpa',
        nominal: 1000,
        tipe: TransactionType.income,
        tanggal: DateTime(2026, 3, 2).millisecondsSinceEpoch,
        createdAt: 999,
      );
      expect(TransactionDraft.from(source).kategoriId, isNull);
    });

    test(
      'an existing row keeps its wallet, because an edit that drops it is a delete',
      () {
        final source = Transaction(
          id: 9,
          judul: 'Bensin',
          nominal: 50000,
          tipe: TransactionType.expense,
          tanggal: DateTime(2026, 3, 2).millisecondsSinceEpoch,
          createdAt: 999,
          dompetId: 4,
        );
        final draft = TransactionDraft.from(source);
        expect(draft.dompetId, 4);
        expect(
          draft.toTransaction(id: 9, createdAt: 999, now: DateTime(2026, 3, 15)).dompetId,
          4,
        );
      },
    );
  });
}
