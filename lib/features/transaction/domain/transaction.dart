/// Two values the user can pick. `transfer` was cut — see `DESIGN.md` §6.
///
/// [unknown] is never persisted and cannot be written: [toDb] refuses it. It exists only so
/// `fromDb` has somewhere defined to go when it meets a value it does not recognise, which is
/// what would happen if a future migration widened the schema's `CHECK` without updating this
/// file. A row from a newer version should not crash the current one. See `DATABASE.md` §3.
enum TransactionType {
  expense('expense'),
  income('income'),
  unknown('unknown');

  const TransactionType(this.storedValue);

  final String storedValue;

  static TransactionType fromStored(String value) => switch (value) {
    'expense' => TransactionType.expense,
    'income' => TransactionType.income,
    _ => TransactionType.unknown,
  };

  bool get isIncome => this == TransactionType.income;
}

/// Pure Dart. No Flutter, no sqflite — see `AGENTS.md` §4.
class Transaction {
  const Transaction({
    required this.id,
    required this.judul,
    required this.nominal,
    required this.tipe,
    required this.tanggal,
    required this.createdAt,
    this.kategoriId,
    this.dompetId,
    this.catatan,
    this.kategoriNama,
    this.kategoriIconCode,
    this.kategoriColorValue,
    this.dompetNama,
  });

  final int id;
  final String judul;

  /// Always positive. Direction is carried by [tipe], never by a negative number.
  final int nominal;

  final TransactionType tipe;

  /// Epoch milliseconds of local calendar midnight. Mutable, and the field that drives
  /// grouping and the period filter. See `DATABASE.md` §3.
  final int tanggal;

  /// Epoch milliseconds when the row was written. Never mutable; drives ordering within a day
  /// and puts an undone delete back where it was.
  final int createdAt;

  /// Null is a valid, rendered state — "Tanpa Kategori" — and is also what a category delete
  /// leaves behind. Income is null by design: the form has no category field for it.
  final int? kategoriId;

  /// Null after a wallet delete, and for any row written before the picker existed. The form
  /// requires one, and the Dompet screen shows the unattached money rather than hiding it.
  final int? dompetId;

  final String? catatan;

  /// Joined from `kategori` by the repository, all null when [kategoriId] is null.
  final String? kategoriNama;
  final int? kategoriIconCode;
  final int? kategoriColorValue;

  /// Joined from `dompet`, null when [dompetId] is null. The Riwayat list labels an income row
  /// with it, because an income has no category to label itself with.
  final String? dompetNama;

  factory Transaction.fromDb(Map<String, Object?> row) => Transaction(
    id: row['id']! as int,
    judul: row['judul']! as String,
    nominal: row['nominal']! as int,
    tipe: TransactionType.fromStored(row['tipe']! as String),
    tanggal: row['tanggal']! as int,
    createdAt: row['created_at']! as int,
    kategoriId: row['kategori_id'] as int?,
    dompetId: row['dompet_id'] as int?,
    catatan: row['catatan'] as String?,
    kategoriNama: row['kategori_nama'] as String?,
    kategoriIconCode: row['kategori_icon_code'] as int?,
    kategoriColorValue: row['kategori_color_value'] as int?,
    dompetNama: row['dompet_nama'] as String?,
  );

  Map<String, Object?> toDb() {
    if (tipe == TransactionType.unknown) {
      throw StateError('TransactionType.unknown cannot be written');
    }
    return {
      if (id != 0) 'id': id,
      'judul': judul,
      'nominal': nominal,
      'tipe': tipe.storedValue,
      'kategori_id': kategoriId,
      'dompet_id': dompetId,
      'tanggal': tanggal,
      'catatan': catatan,
      'created_at': createdAt,
    };
  }

  Transaction copyWith({
    String? judul,
    int? nominal,
    TransactionType? tipe,
    int? tanggal,
    int? kategoriId,
    bool clearKategori = false,
    int? dompetId,
    bool clearDompet = false,
    String? catatan,
    bool clearCatatan = false,
  }) => Transaction(
    id: id,
    judul: judul ?? this.judul,
    nominal: nominal ?? this.nominal,
    tipe: tipe ?? this.tipe,
    tanggal: tanggal ?? this.tanggal,
    createdAt: createdAt,
    kategoriId: clearKategori ? null : (kategoriId ?? this.kategoriId),
    dompetId: clearDompet ? null : (dompetId ?? this.dompetId),
    catatan: clearCatatan ? null : (catatan ?? this.catatan),
    kategoriNama: kategoriNama,
    kategoriIconCode: kategoriIconCode,
    kategoriColorValue: kategoriColorValue,
    dompetNama: dompetNama,
  );
}
