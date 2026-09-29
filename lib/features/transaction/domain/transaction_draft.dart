import 'package:caqu/core/utils/date_format.dart';

import 'transaction.dart';

/// A parse of the rupiah field, or null when the text cannot be one. Separators are stripped
/// rather than rejected, so a paste of "Rp 45.000" is accepted and a lone "Rp" is not.
int? parseNominal(String raw) {
  final digits = raw.replaceAll(RegExp(r'\D'), '');
  if (digits.isEmpty) return null;
  final value = int.tryParse(digits);
  return value != null && value > 0 ? value : null;
}

/// The three validation messages, each attached to the field that produced it. Null means the
/// field passed. One object rather than a list of strings, because a list loses the association.
class DraftValidation {
  const DraftValidation({this.nominal, this.judul, this.tanggal});

  final String? nominal;
  final String? judul;
  final String? tanggal;

  bool get isValid => nominal == null && judul == null && tanggal == null;
}

/// The form's fields as raw user input, before validation. Pure Dart so the rules in [validate]
/// can be unit tested without a widget tree or a keyboard.
class TransactionDraft {
  const TransactionDraft({
    this.judul = '',
    this.nominal = '',
    this.tipe = TransactionType.expense,
    this.kategoriId,
    this.dompetId,
    this.tanggal,
    this.catatan,
  });

  final String judul;

  /// Raw text, not an int. The field is edited as a string and parsed on demand.
  final String nominal;

  final TransactionType tipe;
  final int? kategoriId;

  /// The wallet the row belongs to. The form assigns the one wallet v1 has; null is a legal state
  /// with no rendering of its own, the same as a missing category. See `DATABASE.md` §3.
  final int? dompetId;

  /// A local calendar day. Null means today, resolved at save time.
  final DateTime? tanggal;

  final String? catatan;

  factory TransactionDraft.from(Transaction transaction) => TransactionDraft(
    judul: transaction.judul,
    nominal: transaction.nominal.toString(),
    tipe: transaction.tipe,
    kategoriId: transaction.kategoriId,
    dompetId: transaction.dompetId,
    tanggal: DateTime.fromMillisecondsSinceEpoch(transaction.tanggal),
    catatan: transaction.catatan,
  );

  TransactionDraft copyWith({
    String? judul,
    String? nominal,
    TransactionType? tipe,
    int? kategoriId,
    bool clearKategori = false,
    int? dompetId,
    DateTime? tanggal,
    String? catatan,
  }) => TransactionDraft(
    judul: judul ?? this.judul,
    nominal: nominal ?? this.nominal,
    tipe: tipe ?? this.tipe,
    kategoriId: clearKategori ? null : (kategoriId ?? this.kategoriId),
    dompetId: dompetId ?? this.dompetId,
    tanggal: tanggal ?? this.tanggal,
    catatan: catatan ?? this.catatan,
  );

  DraftValidation validate({DateTime? now}) {
    final today = dayStart(now ?? DateTime.now());
    final date = tanggal;
    return DraftValidation(
      nominal: parseNominal(nominal) == null ? 'Nominal harus lebih dari 0' : null,
      judul: judul.trim().isEmpty ? 'Judul wajib diisi' : null,
      tanggal: (date != null && dayStart(date).isAfter(today))
          ? 'Tanggal tidak bisa di masa depan'
          : null,
    );
  }

  /// The row to write. [id] of 0 inserts; a real id updates, which is what keeps one screen able
  /// to serve both modes. Throws when validation has not passed, so an unvalidated draft cannot
  /// reach the repository.
  Transaction toTransaction({required int id, required int createdAt, DateTime? now}) {
    final amount = parseNominal(nominal);
    if (amount == null) {
      throw ArgumentError.value(nominal, 'nominal', 'harus lebih dari 0');
    }
    if (judul.trim().isEmpty) {
      throw ArgumentError.value(judul, 'judul', 'wajib diisi');
    }
    final day = tanggal ?? now ?? DateTime.now();
    return Transaction(
      id: id,
      judul: judul.trim(),
      nominal: amount,
      tipe: tipe,
      tanggal: dayStart(day).millisecondsSinceEpoch,
      createdAt: createdAt,
      kategoriId: kategoriId,
      dompetId: dompetId,
      catatan: catatan?.trim().isEmpty ?? true ? null : catatan!.trim(),
    );
  }
}
