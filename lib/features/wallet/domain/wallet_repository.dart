import 'wallet.dart';

/// Pure Dart. The sqflite implementation lives in `../data/`.
abstract interface class WalletRepository {
  Future<List<Wallet>> getAll();

  Future<Wallet?> getById(int id);
}
