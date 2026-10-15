import 'package:caqu/core/utils/date_format.dart';
import 'package:caqu/features/category/domain/category.dart';
import 'package:caqu/features/transaction/domain/transaction.dart';
import 'package:caqu/features/transaction/domain/transaction_draft.dart';

import 'scanned_receipt.dart';

TransactionDraft mapScanToDraft(
  ScannedReceipt scan,
  List<Category> categories, {
  DateTime? now,
}) {
  final merchant = scan.merchant?.trim();
  final total = scan.total;
  final currentDay = dayStart(now ?? DateTime.now());
  int? kategoriId;
  final suggestion = scan.categorySuggestion?.trim().toLowerCase();
  if (suggestion != null && suggestion.isNotEmpty) {
    for (final category in categories) {
      if (category.nama.trim().toLowerCase() == suggestion) {
        kategoriId = category.id;
        break;
      }
    }
  }
  DateTime? tanggal;
  final date = scan.date;
  if (date != null) {
    final day = dayStart(date);
    if (!day.isAfter(currentDay)) {
      tanggal = day;
    }
  }
  return TransactionDraft(
    judul: merchant == null || merchant.isEmpty ? '' : merchant,
    nominal: total == null || total <= 0 ? '' : total.toString(),
    tipe: TransactionType.expense,
    kategoriId: kategoriId,
    tanggal: tanggal,
  );
}
