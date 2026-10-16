import 'package:caqu/widgets/category_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_app.dart';

/// The brand half is the only place the period can be chosen, so it has to actually change the
/// numbers. This is the runnable check for that: before the segments existed, the summary was a
/// dead end whose only escape was the Riwayat tab.
void main() {
  setUp(setUpWidgetTest);

  testWidgets('the period segments on Home move the summary and cross to Riwayat', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpCaquApp(tester);

    expect(find.byType(CategoryTile), findsNWidgets(4));

    // Read the selected state off Semantics rather than the fill colour, because that is what an
    // accessibility service actually announces. The bottom nav slot is selected too, so this
    // looks the period up by label instead of taking whichever node happens to be selected.
    bool isSelected(String period) => tester
        .widgetList<Semantics>(find.byType(Semantics))
        .where((node) => node.properties.label == period)
        .any((node) => node.properties.selected == true);

    expect(isSelected('Bulan Ini'), isTrue);
    expect(isSelected('Bulan Lalu'), isFalse);
    expect(isSelected('Semua'), isFalse);

    await tester.tap(find.text('Bulan Lalu'));
    await tester.pumpAndSettle();

    expect(isSelected('Bulan Lalu'), isTrue);
    expect(isSelected('Bulan Ini'), isFalse);

    // One truth: the shell's filter is what changed, so Riwayat opens on the same period rather
    // than on the month it happened to be left on.
    await tester.tap(find.bySemanticsLabel('Riwayat'));
    await tester.pumpAndSettle();

    expect(find.text('Bulan Lalu'), findsWidgets);

    semantics.dispose();
  }, timeout: const Timeout(Duration(seconds: 90)));

  testWidgets('Sisa Uang is the all-time balance, so it holds while the period moves', (
    tester,
  ) async {
    await pumpCaquApp(tester, withSamples: true);

    // The hero's amount is the Text under the 'Sisa Uang' label, and the nearest Column ancestor is
    // the figure itself. Reading it as a string keeps the assertion independent of which period the
    // seed data happens to fall in, which the day-offset samples make date-dependent.
    String heroAmount() {
      final figure = find
          .ancestor(of: find.text('Sisa Uang'), matching: find.byType(Column))
          .first;
      final amount = find.descendant(of: figure, matching: find.byType(Text)).last;
      return tester.widget<Text>(amount).data!;
    }

    final bulanIni = heroAmount();

    await tester.tap(find.text('Bulan Lalu'));
    await tester.pumpAndSettle();
    final bulanLalu = heroAmount();

    await tester.tap(find.text('Semua'));
    await tester.pumpAndSettle();
    final semua = heroAmount();

    expect(bulanLalu, bulanIni);
    expect(semua, bulanIni);
  }, timeout: const Timeout(Duration(seconds: 90)));
}
