import 'package:caqu/core/db/database_providers.dart';
import 'package:caqu/features/report/presentation/report_providers.dart';
import 'package:caqu/features/transaction/presentation/transaction_providers.dart';
import 'package:caqu/features/wallet/data/wallet_repository_sqflite.dart';
import 'package:caqu/features/wallet/domain/wallet.dart';
import 'package:caqu/features/wallet/domain/wallet_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final walletRepositoryProvider = Provider<WalletRepository>(
  (ref) => WalletRepositorySqflite(ref.watch(appDatabaseProvider)),
);

/// Q_WALLET_BALANCES. Each row's [Wallet.saldo] is summed from `transaksi`, so this is one
/// query for the whole screen rather than one per wallet.
///
/// Watches [transactionListProvider] for the same reason [balanceProvider] does: a saved
/// transaction is a saved rupiah in exactly one wallet's figure, and a deleted one is a deleted
/// rupiah. Without the watch, the Dompet screen would show a figure that no longer matches the
/// rows behind it. See `DATABASE.md` §5.5.
final walletListProvider = FutureProvider<List<Wallet>>((ref) {
  ref.watch(transactionListProvider);
  return ref.watch(walletRepositoryProvider).getAll();
}, retry: (count, error) => null);

/// Q_UNATTACHED. Non-zero after a wallet delete, or on any database written before the picker
/// existed, and the Dompet screen renders it so its rows add up to the balance above them.
final unattachedBalanceProvider = FutureProvider<int>((ref) {
  ref.watch(transactionListProvider);
  return ref.watch(walletRepositoryProvider).unattachedBalance();
}, retry: (count, error) => null);

/// Q_BALANCE. Summed from `transaksi`, not read from the `dompet.saldo` column, so there is one
/// place that computes a balance. Not date-scoped: a balance is a balance. See `DATABASE.md` §3.
///
/// Watches [transactionListProvider] because a deleted transaction is a deleted rupiah and this
/// figure is the sum of every one of them.
final balanceProvider = FutureProvider<int>((ref) {
  ref.watch(transactionListProvider);
  return ref.watch(reportRepositoryProvider).balance();
}, retry: (count, error) => null);
