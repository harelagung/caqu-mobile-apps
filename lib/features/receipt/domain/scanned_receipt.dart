import 'package:caqu/features/transaction/domain/transaction_item.dart';

class ScannedReceipt {
  const ScannedReceipt({
    this.merchant,
    this.date,
    this.total,
    this.categorySuggestion,
    this.items = const [],
  });

  final String? merchant;
  final DateTime? date;
  final int? total;
  final String? categorySuggestion;

  /// Validated rows, bad rows already dropped. Informational: the form never
  /// recomputes `total` from this list.
  final List<TransactionItem> items;
}
