import 'package:caqu/core/db/database_providers.dart';
import 'package:caqu/core/utils/date_format.dart';
import 'package:caqu/features/category/presentation/category_providers.dart';
import 'package:caqu/features/priority/data/priority_repository_sqflite.dart';
import 'package:caqu/features/priority/domain/priority_data.dart';
import 'package:caqu/features/priority/domain/priority_repository.dart';
import 'package:caqu/features/transaction/presentation/transaction_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final priorityRepositoryProvider = Provider<PriorityRepository>(
  (ref) => PriorityRepositorySqflite(ref.watch(appDatabaseProvider)),
);

/// The month the ranking describes. Defaults to the running month; the screen can step back but
/// never forward past today.
final priorityMonthProvider = NotifierProvider<PriorityMonthNotifier, DateTime>(
  PriorityMonthNotifier.new,
);

class PriorityMonthNotifier extends Notifier<DateTime> {
  @override
  DateTime build() => monthStart(DateTime.now());

  void previous() => state = DateTime(state.year, state.month - 1);

  void next() {
    final candidate = DateTime(state.year, state.month + 1);
    if (candidate.isAfter(monthStart(DateTime.now()))) return;
    state = candidate;
  }
}

/// Watches the same write signal as the report: [transactionListProvider] is where a save or a
/// delete lands, and [categoryListProvider] is where a rename or a necessity change lands.
final priorityDataProvider = FutureProvider<PriorityData>((ref) {
  ref.watch(transactionListProvider);
  ref.watch(categoryListProvider);
  final month = ref.watch(priorityMonthProvider);
  return ref.watch(priorityRepositoryProvider).forMonth(month);
}, retry: (count, error) => null);
