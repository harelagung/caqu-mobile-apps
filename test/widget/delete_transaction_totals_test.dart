import 'package:caqu/widgets/category_tile.dart';
import 'package:caqu/widgets/monthly_summary_card.dart';
import 'package:caqu/widgets/transaction_list_item.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_app.dart';

/// The reported bug: deleting an income from the detail screen left Rp 500.000 sitting in the
/// "Semua" summary, because that path never invalidated the summary provider.
///
/// Swipe-to-delete is deliberately *not* the path here. It already invalidated the summary, so a
/// test driving it would pass with the bug present. The detail screen is the path that was broken,
/// and it is the one this drives end to end.
void main() {
  setUpAll(setUpWidgetTest);

  testWidgets('deleting from the detail screen takes the amount out of the summary', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();

    await pumpCaquApp(tester);

    // Riwayat lives in an IndexedStack, so it is built from the start but sits off-screen. Tapping
    // the tab is what puts its rows under the tester's fingers.
    await tester.tap(find.bySemanticsLabel('Riwayat'));
    await tester.pumpAndSettle();

    final card = find.byType(MonthlySummaryCard);

    // Record the transaction through the real form, so the row the delete targets is a row the
    // app created rather than a fixture planted behind its back.
    await tester.tap(find.bySemanticsLabel('Beranda'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CategoryTile, 'Pemasukan'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), '500000');
    await tester.enterText(find.byType(TextFormField).at(1), 'Bonus');
    // Income has no category row, so the wallet is the only thing left to fill in. Left
    // unchosen it would block the save, and the row is where the user sees that.
    expect(find.text('Kategori'), findsNothing);
    await tester.tap(find.text('Pilih dompet'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dompet Utama'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Simpan'));
    await tester.tap(find.text('Simpan'));
    await pumpUntil(tester, () => find.text('Tambah Transaksi').evaluate().isEmpty);
    await tester.pumpAndSettle();

    // The summary is what the bug is about, so it is asserted before the delete: a test that only
    // checked the state afterwards would pass on a summary that never showed the amount at all.
    //
    // The card lives in Riwayat, and Riwayat is one slot of an IndexedStack: it is off-stage while
    // Home is showing, and `find.text` skips off-stage widgets. So the tab is switched first and
    // every assertion below runs with Riwayat selected, which is also where a user would look.
    await tester.tap(find.bySemanticsLabel('Riwayat'));
    await tester.pumpAndSettle();

    expect(find.descendant(of: card, matching: find.text('Rp 500.000')), findsOneWidget);
    expect(find.byType(TransactionListItem), findsOneWidget);

    await tester.tap(find.byType(TransactionListItem));
    await tester.pumpAndSettle();

    // The delete lives in the detail app bar. It is a tooltip, not a label, so it is found by
    // tooltip rather than by text — the confirm dialog below has a button reading the same word.
    await tester.tap(find.byTooltip('Hapus'));
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(of: find.byType(AlertDialog), matching: find.text('Hapus')),
    );
    await pumpUntil(tester, () => find.byType(AlertDialog).evaluate().isEmpty);
    await tester.pumpAndSettle();

    // The card did not move to Rp 0 by accident: both totals read zero, which is two figures and
    // not one. Had the delete not landed, the income figure would still be there.
    expect(find.descendant(of: card, matching: find.text('Rp 500.000')), findsNothing);
    expect(find.descendant(of: card, matching: find.text('Rp 0')), findsNWidgets(2));

    // And the row is gone from the list, so the summary is not describing a row that is still on
    // screen.
    expect(find.byType(TransactionListItem), findsNothing);

    semantics.dispose();
  }, timeout: const Timeout(Duration(seconds: 90)));
}
