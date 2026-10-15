import 'package:caqu/features/category/domain/category.dart';
import 'package:caqu/features/receipt/domain/scan_draft_mapper.dart';
import 'package:caqu/features/receipt/domain/scanned_receipt.dart';
import 'package:caqu/features/transaction/domain/transaction.dart';
import 'package:flutter_test/flutter_test.dart';

Category testCategory({required int id, required String nama}) =>
    Category(id: id, nama: nama, iconCode: 0, colorValue: 0, createdAt: 0);

void main() {
  final now = DateTime(2026, 10, 14);
  final categories = [
    testCategory(id: 1, nama: 'Makanan'),
    testCategory(id: 2, nama: 'Transport'),
  ];

  group('mapScanToDraft', () {
    test('maps a full result', () {
      final scan = ScannedReceipt(
        merchant: 'Indomaret',
        date: DateTime(2026, 10, 13),
        total: 47500,
        categorySuggestion: 'Makanan',
      );
      final draft = mapScanToDraft(scan, categories, now: now);
      expect(draft.judul, 'Indomaret');
      expect(draft.nominal, '47500');
      expect(draft.tipe, TransactionType.expense);
      expect(draft.kategoriId, 1);
      expect(draft.tanggal, DateTime(2026, 10, 13));
      expect(draft.dompetId, isNull);
      expect(draft.catatan, isNull);
    });

    test('maps every null field to an empty draft', () {
      const scan = ScannedReceipt();
      final draft = mapScanToDraft(scan, categories, now: now);
      expect(draft.judul, '');
      expect(draft.nominal, '');
      expect(draft.kategoriId, isNull);
      expect(draft.tanggal, isNull);
      expect(draft.dompetId, isNull);
    });

    test('leaves kategoriId null for an unknown category', () {
      const scan = ScannedReceipt(categorySuggestion: 'Kosmetik');
      final draft = mapScanToDraft(scan, categories, now: now);
      expect(draft.kategoriId, isNull);
    });

    test('matches the category name case-insensitively', () {
      const lower = ScannedReceipt(categorySuggestion: 'makanan');
      const upper = ScannedReceipt(categorySuggestion: 'MAKANAN');
      expect(mapScanToDraft(lower, categories, now: now).kategoriId, 1);
      expect(mapScanToDraft(upper, categories, now: now).kategoriId, 1);
    });

    test('nulls a future date', () {
      final scan = ScannedReceipt(date: DateTime(2026, 10, 15));
      final draft = mapScanToDraft(scan, categories, now: now);
      expect(draft.tanggal, isNull);
    });

    test('treats zero and negative totals as missing', () {
      const zero = ScannedReceipt(total: 0);
      const negative = ScannedReceipt(total: -500);
      expect(mapScanToDraft(zero, categories, now: now).nominal, '');
      expect(mapScanToDraft(negative, categories, now: now).nominal, '');
    });
  });
}
