import 'package:caqu/core/utils/currency_format.dart';
import 'package:caqu/core/utils/date_format.dart';
import 'package:caqu/features/transaction/data/transaction_repository_sqflite.dart';
import 'package:caqu/features/transaction/domain/transaction.dart';
import 'package:caqu/features/transaction/domain/transaction_filter.dart';
import 'package:caqu/features/wallet/presentation/wallet_providers.dart';
import 'package:caqu/widgets/category_tile.dart';
import 'package:caqu/widgets/transaction_list_item.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_app.dart';

/// T26. One flow, end to end, through the real widgets: lock gate, the Home tile that presets the
/// direction, the form, the repository, and the list that has to notice.
///
/// The database starts with categories and no transactions, so the single row this asserts on
/// cannot be a leftover. A `ProviderContainer` test would prove the notifier agrees with itself;
/// the handoffs between the widgets are the parts that actually break.
void main() {
  setUpAll(setUpWidgetTest);

  testWidgets('a transaction saved from the Home tile lands in the Riwayat list', (
    tester,
  ) async {
    // Disposed at the end of the body, not in a tearDown: the binding's end-of-test verification
    // runs first and fails the test if the handle is still open.
    final semantics = tester.ensureSemantics();

    final appDatabase = await pumpCaquApp(tester);
    final transactions = TransactionRepositorySqflite(appDatabase);

    // Reaching the tiles proves the database override and the preferences mock both landed, and
    // that the app got past the splash. A failed provider read is an AsyncError, not a throw, so a
    // missing override leaves the app on its splash and the test would otherwise pass on the
    // splash's "Caqu". The lock screen never appears either: the lock is off until Profile says
    // otherwise, so this is also the assertion that the default is off.
    expect(find.byType(CategoryTile), findsNWidgets(4));
    expect(find.text('Masukkan PIN'), findsNothing);

    // Tapping the tile is what carries the direction into the form.
    await tester.tap(find.widgetWithText(CategoryTile, 'Pengeluaran'));
    await tester.pumpAndSettle();

    expect(find.text('Tambah Transaksi'), findsOneWidget);
    // The two type segments are the only widgets on this screen that declare Semantics.selected,
    // so exactly one of two being selected is the preset having landed.
    final segments = tester
        .widgetList<Semantics>(find.byType(Semantics))
        .where((s) => s.properties.selected != null)
        .toList();
    expect(segments, hasLength(2));
    expect(
      segments.where((s) => s.properties.selected == true),
      hasLength(1),
      reason: 'the Pengeluaran tile must leave the expense segment selected',
    );

    // No Keys on the form, and three TextFormFields in tree order: amount, judul, catatan.
    await tester.enterText(find.byType(TextFormField).at(0), '45000');
    await tester.enterText(find.byType(TextFormField).at(1), 'Kopi susu');

    // Grouped as it is typed, not only on the row it becomes.
    expect(find.text('45.000'), findsOneWidget);

    // The date is left alone. It must already read today, or "leave it as today" is not a claim.
    expect(find.text(formatTanggalPendek(DateTime.now())), findsOneWidget);

    // The row reads "Pilih kategori" until something is chosen: there is no "Tanpa Kategori" to
    // fall back on, and an expense that has not said what it was for cannot be saved.
    expect(find.text('Pilih kategori'), findsOneWidget);
    await tester.tap(find.text('Pilih kategori'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Makanan'));
    await tester.pumpAndSettle();
    expect(find.text('Makanan'), findsOneWidget);

    // The wallet is chosen, not assumed. A second one is planted behind the form's back, so
    // tapping the row and picking the *other* wallet only works if the value on the row is the
    // one that gets written — an implicit "first wallet" default passes this test either way.
    final container = ProviderScope.containerOf(
      tester.element(find.text('Tambah Transaksi')),
    );
    final db = await appDatabase.database;
    final walletId = await db.insert('dompet', {
      'nama': 'Dana darurat',
      'saldo': 0,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
    // Fund the wallet so the 45.000 expense is selectable at all: the picker disables a wallet the
    // expense would drive negative, and a zero-balance wallet would refuse it.
    await db.insert('transaksi', {
      'judul': 'Saldo awal',
      'nominal': 100000,
      'tipe': 'income',
      'kategori_id': null,
      'dompet_id': walletId,
      'tanggal': DateTime.now().millisecondsSinceEpoch,
      'catatan': null,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
    container.invalidate(walletListProvider);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pilih dompet'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dana darurat'));
    await tester.pumpAndSettle();
    expect(find.text('Dana darurat'), findsOneWidget);

    await tester.ensureVisible(find.text('Simpan'));
    await tester.tap(find.text('Simpan'));
    await pumpUntil(tester, () => find.text('Tambah Transaksi').evaluate().isEmpty);
    await tester.pumpAndSettle();

    // The form popped.
    expect(find.text('Tambah Transaksi'), findsNothing);

    // AppShell is an IndexedStack, so Riwayat was already mounted and already resolved before the
    // save. Tapping the tab shows the refetched list, which is the assertion that matters: a test
    // that only checked the pop would pass with a list that never refreshes.
    await tester.tap(find.bySemanticsLabel('Riwayat'));
    await tester.pumpAndSettle();

    expect(find.text('Hari ini'), findsOneWidget);
    // The saved expense plus the funding income the picker required.
    expect(find.byType(TransactionListItem), findsNWidgets(2));

    final row = find.byType(TransactionListItem);
    expect(find.descendant(of: row, matching: find.text('Kopi susu')), findsOneWidget);
    expect(find.descendant(of: row, matching: find.text('Makanan')), findsOneWidget);
    // formatRupiahSigned signs an expense with U+2212 MINUS SIGN, not a hyphen. Computing the
    // string beats pasting it, because a pasted hyphen silently never matches.
    expect(
      find.descendant(
        of: row,
        matching: find.text(formatRupiahSigned(45000, isIncome: false)),
      ),
      findsOneWidget,
    );

    // And the row on screen is the row in the database, with the direction the tile preset.
    final saved = await transactions.list(const TransactionFilter());
    expect(saved, hasLength(2));
    final expense = saved.firstWhere((t) => t.tipe == TransactionType.expense);
    expect(expense.judul, 'Kopi susu');
    expect(expense.nominal, 45000);
    expect(expense.kategoriNama, 'Makanan');
    // The wallet the row showed, not the first one in the table. A null here is the bug this
    // guards: every transaction the user enters was landing outside every wallet.
    expect(expense.dompetNama, 'Dana darurat');
    expect(expense.dompetId, isNotNull);

    semantics.dispose();
  }, timeout: const Timeout(Duration(seconds: 90)));
}
