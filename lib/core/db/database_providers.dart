import 'package:caqu/core/db/app_database.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final appDatabase = AppDatabase();
  ref.onDispose(appDatabase.close);
  return appDatabase;
});

/// Gates the root on the schema being created and seeded, so the first screen a user sees is not
/// waiting on `openDatabase`. No retry: a database that will not open will not open on a second
/// attempt, and the infinite default would leave the root on its splash with nothing to read.
final databaseReadyProvider = FutureProvider<void>(
  (ref) async => ref.watch(appDatabaseProvider).database,
  retry: (count, error) => null,
);
