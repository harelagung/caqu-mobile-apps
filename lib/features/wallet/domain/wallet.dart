/// Pure Dart. No Flutter, no sqflite — see `AGENTS.md` §4.
class Wallet {
  const Wallet({
    required this.id,
    required this.nama,
    required this.saldo,
    required this.createdAt,
  });

  final int id;
  final String nama;

  /// The balance this wallet displays: income minus expense summed from `transaksi` at read
  /// time, which is the only place a balance is computed. It is not the `dompet.saldo` column,
  /// which is written once at its default and read nowhere. See `DATABASE.md` §3 and §5.5.
  ///
  /// Negative is a real state. Clamping it would tell a user who is in debt that they are not.
  final int saldo;

  final int createdAt;

  factory Wallet.fromDb(Map<String, Object?> row) => Wallet(
    id: row['id']! as int,
    nama: row['nama']! as String,
    saldo: row['saldo']! as int,
    createdAt: row['created_at']! as int,
  );
}
