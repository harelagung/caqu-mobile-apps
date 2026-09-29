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

final walletListProvider = FutureProvider<List<Wallet>>(
  (ref) => ref.watch(walletRepositoryProvider).getAll(),
  retry: (count, error) => null,
);

/// Q_BALANCE. Summed from `transaksi`, not read from the `dompet.saldo` column, so there is one
/// place that computes a balance. Not date-scoped: a balance is a balance. See `DATABASE.md` §3.
///
/// Watches [transactionListProvider] because a deleted transaction is a deleted rupiah and this
/// figure is the sum of every one of them.
final balanceProvider = FutureProvider<int>((ref) {
  ref.watch(transactionListProvider);
  return ref.watch(reportRepositoryProvider).balance();
}, retry: (count, error) => null);
