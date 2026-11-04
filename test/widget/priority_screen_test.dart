import 'package:caqu/core/utils/date_format.dart';
import 'package:caqu/features/priority/presentation/priority_screen.dart';
import 'package:caqu/features/report/presentation/laporan_screen.dart';
import 'package:caqu/widgets/category_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_app.dart';

void main() {
  setUp(setUpWidgetTest);

  Future<void> openPriority(WidgetTester tester) async {
    await tester.tap(find.widgetWithText(CategoryTile, 'Laporan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Prioritas Hemat'));
    await tester.pumpAndSettle();
  }

  Finder priorityScrollable() => find
      .descendant(of: find.byType(PriorityScreen), matching: find.byType(Scrollable))
      .first;

  Future<void> openMethod(WidgetTester tester) async {
    final scrollable = priorityScrollable();
    await tester.scrollUntilVisible(
      find.text('Cara menghitung'),
      400,
      scrollable: scrollable,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cara menghitung'));
    await tester.pumpAndSettle();
  }

  testWidgets('opens with a plain-language ranking and method details', (tester) async {
    await pumpCaquApp(tester, withSamples: true);
    await openPriority(tester);

    expect(find.byType(PriorityScreen), findsOneWidget);
    expect(find.text('Urutan prioritas'), findsOneWidget);
    expect(find.text('Paling atas berarti paling perlu diperhatikan.'), findsOneWidget);
    expect(find.textContaining('SAW'), findsNothing);
    expect(find.textContaining('C1'), findsNothing);
    expect(find.text('V'), findsNothing);

    await openMethod(tester);

    expect(find.text('Porsi pengeluaran'), findsOneWidget);
    expect(find.textContaining('26,51%'), findsOneWidget);
    expect(find.textContaining('0,80 berarti'), findsOneWidget);
    expect(find.textContaining('makin dekat 1'), findsOneWidget);
    expect(find.text('Rincian angka per kategori'), findsOneWidget);
    expect(find.textContaining('normalisasi'), findsNothing);

    final scrollable = priorityScrollable();
    await tester.scrollUntilVisible(
      find.text('Rincian angka per kategori'),
      400,
      scrollable: scrollable,
    );
    await tester.pumpAndSettle();
    expect(find.text('Makanan'), findsWidgets);
    expect(find.text('Nilai asli, lalu nilai 0–1.'), findsOneWidget);
  }, timeout: const Timeout(Duration(seconds: 90)));

  testWidgets('the month arrows stop at the running month', (tester) async {
    await pumpCaquApp(tester, withSamples: true);
    await openPriority(tester);

    final now = DateTime.now();
    final currentLabel = formatBulanTahun(now);
    expect(find.text(currentLabel), findsOneWidget);

    final nextButton = find.widgetWithIcon(IconButton, Icons.chevron_right);
    expect(tester.widget<IconButton>(nextButton).onPressed, isNull);

    await tester.tap(find.widgetWithIcon(IconButton, Icons.chevron_left));
    await tester.pumpAndSettle();

    final previousLabel = formatBulanTahun(DateTime(now.year, now.month - 1));
    expect(find.text(previousLabel), findsOneWidget);
    expect(tester.widget<IconButton>(nextButton).onPressed, isNotNull);

    await tester.tap(nextButton);
    await tester.pumpAndSettle();
    expect(find.text(currentLabel), findsOneWidget);
  }, timeout: const Timeout(Duration(seconds: 90)));

  testWidgets('a fresh default install shows the empty state', (tester) async {
    await pumpCaquApp(tester);
    await openPriority(tester);

    expect(find.text('Belum ada pengeluaran'), findsOneWidget);
    expect(find.textContaining('Pilih bulan lain'), findsOneWidget);
    expect(find.text('Urutan prioritas'), findsNothing);
    expect(find.text('Cara menghitung'), findsNothing);
  }, timeout: const Timeout(Duration(seconds: 90)));

  testWidgets('an empty month shows the empty state instead of a zero ranking', (
    tester,
  ) async {
    await pumpCaquApp(tester, withSamples: true);
    await openPriority(tester);

    for (var i = 0; i < 3; i++) {
      await tester.tap(find.widgetWithIcon(IconButton, Icons.chevron_left));
      await tester.pumpAndSettle();
    }

    expect(find.text('Belum ada pengeluaran'), findsOneWidget);
    expect(find.textContaining('Pilih bulan lain'), findsOneWidget);
    expect(find.text('Urutan prioritas'), findsNothing);
    expect(find.text('Cara menghitung'), findsNothing);
  }, timeout: const Timeout(Duration(seconds: 90)));

  testWidgets('a narrow phone uses detail cards instead of a clipped table', (
    tester,
  ) async {
    await pumpCaquApp(tester, withSamples: true);
    await openPriority(tester);
    tester.view.physicalSize = const Size(960, 1920);
    tester.view.devicePixelRatio = 3;
    await tester.pumpAndSettle();

    await openMethod(tester);

    expect(find.text('Rincian angka per kategori'), findsOneWidget);
    expect(find.text('Nilai asli, lalu nilai 0–1.'), findsOneWidget);
    expect(find.byType(Table), findsNothing);
    expect(tester.takeException(), isNull);
  }, timeout: const Timeout(Duration(seconds: 90)));

  testWidgets('a wide layout keeps the calculation table', (tester) async {
    await pumpCaquApp(tester, withSamples: true);
    await openPriority(tester);
    tester.view.physicalSize = const Size(1600, 2400);
    tester.view.devicePixelRatio = 2;
    await tester.pumpAndSettle();

    await openMethod(tester);

    expect(find.byType(Table), findsOneWidget);
    expect(find.text('Kategori'), findsOneWidget);
    expect(tester.takeException(), isNull);
  }, timeout: const Timeout(Duration(seconds: 90)));

  testWidgets('back returns to the report', (tester) async {
    await pumpCaquApp(tester, withSamples: true);
    await openPriority(tester);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    expect(find.byType(PriorityScreen), findsNothing);
    expect(find.byType(LaporanScreen), findsOneWidget);
  }, timeout: const Timeout(Duration(seconds: 90)));
}
