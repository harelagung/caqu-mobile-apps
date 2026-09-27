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

  /// A stored opening figure, not the balance the app displays. The displayed balance is summed
  /// from `transaksi` at read time, because a stored total is a second source of truth and two
  /// sources of truth disagree eventually. See `DATABASE.md` §3.
  final int saldo;

  final int createdAt;

  factory Wallet.fromDb(Map<String, Object?> row) => Wallet(
    id: row['id']! as int,
    nama: row['nama']! as String,
    saldo: row['saldo']! as int,
    createdAt: row['created_at']! as int,
  );
}
