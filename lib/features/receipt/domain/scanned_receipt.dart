class ScannedReceipt {
  const ScannedReceipt({this.merchant, this.date, this.total, this.categorySuggestion});

  final String? merchant;
  final DateTime? date;
  final int? total;
  final String? categorySuggestion;
}
