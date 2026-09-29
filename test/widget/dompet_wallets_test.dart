import 'package:caqu/core/db/app_database.dart';
import 'package:caqu/features/transaction/data/transaction_repository_sqflite.dart';
import 'package:caqu/features/transaction/domain/transaction.dart';
import 'package:caqu/features/transaction/presentation/transaction_providers.dart';
import 'package:caqu/features/wallet/presentation/wallet_providers.dart';
import 'package:caqu/widgets/category_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/in_memory_db.dart';
import '../support/test_app.dart';

/// F06. The Dompet screen used to be a read-only balance over one seeded wallet, with no way to
/// change anything. These drive it the way a user does: wipe, add wallets, move money into one,
/// then read the figures back off the rows and delete a wallet out from under its transactions.
void main() {
  setUp(setUpWidgetTest);

  /// Anchored on the app root, not on a tab: a finder inside the `IndexedStack` finds nothing
  /// once another tab is on top, and the second test asks for this while Dompet is pushed.
  ProviderContainer containerOf(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));

  /// "Hapus Semua Data" leaves no wallet, which is the only way to reach the empty state on a
  /// device that has never been wiped. Applied through the app's own handle so the screen reads
  /// the same database the widgets do.
  Future<AppDatabase> pumpWipedApp(WidgetTester tester) async {
    final appDatabase = await pumpCaquApp(tester);
    await appDatabase.clearAllData();
    final container = containerOf(tester);
    container.invalidate(transactionListProvider);
    container.invalidate(walletListProvider);
    container.invalidate(unattachedBalanceProvider);
    await tester.pumpAndSettle();
    return appDatabase;
  }

  Future<void> openDompet(WidgetTester tester) async {
    await tester.tap(find.widgetWithText(CategoryTile, 'Dompet'));
    await tester.pumpAndSettle();
  }

  Future<void> addWallet(WidgetTester tester, String name) async {
    await tester.tap(find.widgetWithText(FilledButton, 'Tambah Dompet'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), name);
    await tester.tap(find.widgetWithText(FilledButton, 'Tambah'));
    await tester.pumpAndSettle();
  }

  testWidgets('after a wipe the screen offers to create a wallet, and does', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpWipedApp(tester);
    await openDompet(tester);

    expect(find.text('Belum ada dompet'), findsOneWidget);
    expect(find.text('Dompet Utama'), findsNothing);

    await addWallet(tester, 'Dompet harian');

    expect(find.text('Dompet harian'), findsOneWidget);
    expect(find.text('Belum ada dompet'), findsNothing);
    // Nothing has been spent, so the row reads Rp 0 and the balance above it agrees.
    expect(find.text('Rp 0'), findsWidgets);
    expect(find.widgetWithText(FilledButton, 'Tambah Dompet'), findsOneWidget);

    semantics.dispose();
  }, timeout: const Timeout(Duration(seconds: 90)));

  testWidgets('a transaction lands in the wallet it was picked in, and only there', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final appDatabase = await pumpWipedApp(tester);
    await openDompet(tester);
    await addWallet(tester, 'Dompet harian');
    await addWallet(tester, 'Dana darurat');

    // Straight into the table: the form needs a category for an expense and a pick for the
    // wallet, and this test is about the screen reading the row, not about writing it. It goes
    // into the second wallet, so the one it is about to delete is the one that holds the money.
    final db = await appDatabase.database;
    final walletId =
        (await db.query(
              'dompet',
              where: 'nama = ?',
              whereArgs: ['Dana darurat'],
            )).first['id']!
            as int;

    await insertTransaksi(
      appDatabase,
      TransactionRepositorySqflite(appDatabase),
      judul: 'Gaji',
      nominal: 2000000,
      tipe: TransactionType.income,
      dompetId: walletId,
    );
    containerOf(tester).invalidate(transactionListProvider);
    await tester.pumpAndSettle();

    // Only the wallet it was written in moved. The other row still reads Rp 0, which is the whole
    // point of grouping in SQL: the Dart side never splits the total between two rows.
    expect(
      find.text('Rp 2.000.000'),
      findsNWidgets(2),
      reason: 'the balance and the one row',
    );
    expect(find.text('Rp 0'), findsOneWidget, reason: 'and only the other wallet');
    expect(find.text('Dana darurat'), findsOneWidget);

    await tester.tap(find.text('Dana darurat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus dompet'));
    await tester.pumpAndSettle();
    // Counted at delete time, so the dialog can say what it is about to detach.
    expect(
      find.text(
        '1 transaksi akan kehilangan dompetnya. Transaksinya tidak dihapus, '
        'hanya pindah ke "Tanpa dompet".',
      ),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(TextButton, 'Hapus'));
    await tester.pumpAndSettle();

    // Detached, not deleted: the wallet row is gone, the money is still on screen, and it moved
    // to the bucket rather than disappearing from the balance.
    expect(find.text('Dana darurat'), findsNothing);
    expect(find.text('Dompet harian'), findsOneWidget);
    expect(find.text('Tanpa dompet'), findsOneWidget);
    expect(find.text('Rp 2.000.000'), findsWidgets);
    expect(await _count(appDatabase, 'transaksi'), 1);

    semantics.dispose();
  }, timeout: const Timeout(Duration(seconds: 90)));
}

Future<int> _count(AppDatabase appDatabase, String table) async {
  final db = await appDatabase.database;
  final rows = await db.rawQuery('SELECT COUNT(*) AS c FROM $table');
  return rows.first['c'] as int;
}
