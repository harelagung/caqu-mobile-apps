import 'wallet.dart';

/// Pure Dart. The sqflite implementation lives in `../data/`.
abstract interface class WalletRepository {
  /// `Q_WALLET_BALANCES` in `DATABASE.md` §5.5, ordered by id.
  Future<List<Wallet>> getAll();

  Future<int> insert(String nama);

  /// Name only. The balance is derived, so there is no figure to write.
  Future<void> update(int id, String nama);

  /// `Q_COUNT_WALLET`. Feeds the delete confirmation, which must not understate the number of
  /// transactions it is about to detach.
  Future<int> countTransactions(int walletId);

  /// `Q_UNATTACHED` in `DATABASE.md` §5.5. The money in no wallet: from a delete, or from
  /// before the picker existed. The Dompet screen shows it so the rows add up to the balance.
  Future<int> unattachedBalance();

  /// One DELETE. Detaching the transactions is the schema's `ON DELETE SET NULL`, not this
  /// method's job — see `DATABASE.md` §3.
  Future<void> delete(int id);
}
