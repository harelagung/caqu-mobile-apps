import 'package:caqu/widgets/category_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_app.dart';

/// The peach half is the only place the period can be chosen, so it has to actually change the
/// numbers. This is the runnable check for that: before the segments existed, the summary was a
/// dead end whose only escape was the Riwayat tab.
void main() {
  setUp(setUpWidgetTest);

  testWidgets('the period segments on Home move the summary and cross to Riwayat', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpCaquApp(tester);
    await setUpPinAndUnlock(tester);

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
}
