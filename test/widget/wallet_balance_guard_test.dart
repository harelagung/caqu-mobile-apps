import 'package:caqu/core/db/app_database.dart';
import 'package:caqu/features/transaction/data/transaction_repository_sqflite.dart';
import 'package:caqu/features/transaction/domain/transaction_filter.dart';
import 'package:caqu/features/wallet/presentation/wallet_providers.dart';
import 'package:caqu/widgets/category_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_app.dart';

/// The form must not be able to drive a wallet negative. The picker is where that is seen, and the
/// save re-check is what makes it hold when the amount changes after a wallet is chosen.
void main() {
  setUp(setUpWidgetTest);

  ProviderContainer containerOf(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));

  /// Moves money into the seeded wallet so it has a balance to spend against. A balance is a
  /// derived figure, so it can only arrive as a transaction.
  Future<void> fundWallet(
    WidgetTester tester,
    AppDatabase appDatabase,
    int nominal,
  ) async {
    final db = await appDatabase.database;
    final walletId = (await db.query('dompet')).first['id']! as int;
    await db.insert('transaksi', {
      'judul': 'Saldo awal',
      'nominal': nominal,
      'tipe': 'income',
      'kategori_id': null,
      'dompet_id': walletId,
      'tanggal': DateTime.now().millisecondsSinceEpoch,
      'catatan': null,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
    containerOf(tester).invalidate(walletListProvider);
    await tester.pumpAndSettle();
  }

  Future<void> openExpenseForm(WidgetTester tester) async {
    await tester.tap(find.widgetWithText(CategoryTile, 'Pengeluaran'));
    await tester.pumpAndSettle();
    expect(find.text('Tambah Transaksi'), findsOneWidget);
  }

  testWidgets('the picker disables a wallet the expense would overdraw', (tester) async {
    await pumpCaquApp(tester);
    await openExpenseForm(tester);

    await tester.enterText(find.byType(TextFormField).at(0), '45000');

    await tester.tap(find.text('Pilih dompet'));
    await tester.pumpAndSettle();

    // Listed, not hidden: the balance is the reason it cannot be picked.
    final row = tester.widget<ListTile>(find.widgetWithText(ListTile, 'Dompet Utama'));
    expect(row.enabled, isFalse);
    expect(find.text('Rp 0'), findsOneWidget);
    expect(find.text('Tidak ada dompet dengan saldo cukup.'), findsOneWidget);
  }, timeout: const Timeout(Duration(seconds: 90)));

  testWidgets('a save that would overdraw is refused after the amount changes', (
    tester,
  ) async {
    final appDatabase = await pumpCaquApp(tester);
    await fundWallet(tester, appDatabase, 100000);
    await openExpenseForm(tester);

    // Pick a wallet while 50.000 fits, then raise the amount past the balance.
    await tester.enterText(find.byType(TextFormField).at(0), '50000');
    await tester.tap(find.text('Pilih dompet'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dompet Utama'));
    await tester.pumpAndSettle();
    expect(find.text('Dompet Utama'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), '200000');
    await tester.enterText(find.byType(TextFormField).at(1), 'Belanja besar');
    await tester.tap(find.text('Pilih kategori'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Makanan'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Simpan'));
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('Saldo dompet tidak cukup'), findsOneWidget);
    expect(find.text('Tambah Transaksi'), findsOneWidget);

    final saved = await TransactionRepositorySqflite(appDatabase)
        .list(const TransactionFilter());
    expect(saved.where((t) => t.judul == 'Belanja besar'), isEmpty);
  }, timeout: const Timeout(Duration(seconds: 90)));
}
