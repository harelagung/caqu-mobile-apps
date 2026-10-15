/// One line item of a scanned receipt, as the user edited it before saving.
/// Pure Dart. No Flutter, no sqflite — see `AGENTS.md` §4.
class TransactionItem {
  const TransactionItem({
    this.id = 0,
    this.transaksiId = 0,
    required this.nama,
    required this.qty,
    required this.harga,
    this.isFee = false,
  });

  final int id;
  final int transaksiId;
  final String nama;
  final int qty;

  /// Per-unit rupiah. Never a computed line total: the stored values are independent
  /// facts, and the sum is derived at the UI edge. See `DATABASE.md` §3.
  final int harga;

  /// A fee line read as a lump sum (a scan's tax), so it has no quantity to edit. Always
  /// `qty` 1. The form and the detail screen drop the `×` for it; a goods row keeps both.
  final bool isFee;

  int get lineTotal => qty * harga;

  /// The trust boundary for every row coming back from the scan API (`API.md` §6).
  /// Null means the row is dropped, never the whole result.
  ///
  /// A string price is stripped of separators rather than rejected, the same rule
  /// [parseNominal] applies to the amount field: the editor formats while typing, so
  /// requiring bare digits would reject the editor's own output.
  static TransactionItem? tryParse(Object? nama, Object? qty, Object? harga) {
    final name = nama is String ? nama.trim() : '';
    if (name.isEmpty || name.length > 100) return null;
    if (qty is! int || qty < 1) return null;
    final int? price = harga is int
        ? harga
        : (harga is String ? int.tryParse(harga.replaceAll(RegExp(r'\D'), '')) : null);
    if (price == null || price <= 0) return null;
    return TransactionItem(nama: name, qty: qty, harga: price);
  }

  /// Informational only. Displayed next to `nominal`, never stored, never aggregated.
  static int sum(Iterable<TransactionItem> items) {
    var total = 0;
    for (final item in items) {
      total += item.lineTotal;
    }
    return total;
  }

  factory TransactionItem.fromDb(Map<String, Object?> row) => TransactionItem(
    id: row['id']! as int,
    transaksiId: row['transaksi_id']! as int,
    nama: row['nama']! as String,
    qty: row['qty']! as int,
    harga: row['harga']! as int,
    isFee: (row['is_fee'] as int? ?? 0) != 0,
  );

  Map<String, Object?> toDb(int transaksiId) => {
    'transaksi_id': transaksiId,
    'nama': nama,
    'qty': qty,
    'harga': harga,
    'is_fee': isFee ? 1 : 0,
  };
}
