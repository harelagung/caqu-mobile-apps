import 'package:caqu/features/report/presentation/laporan_screen.dart';
import 'package:caqu/features/report/presentation/report_donut_chart.dart';
import 'package:caqu/widgets/category_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_app.dart';

/// The report has a direction toggle, a period control, and a composition ring, none of which the
/// earlier suite rendered. These boot the real app over the seeded rows so the breakdown is
/// non-empty.
void main() {
  setUp(setUpWidgetTest);

  Future<void> openLaporan(WidgetTester tester) async {
    await tester.tap(find.widgetWithText(CategoryTile, 'Laporan'));
    await tester.pumpAndSettle();
  }

  testWidgets('the report opens on Pengeluaran with the ring and the period control', (
    tester,
  ) async {
    await pumpCaquApp(tester, withSamples: true);
    await openLaporan(tester);

    expect(find.byType(LaporanScreen), findsOneWidget);
    expect(find.byType(ReportDonutChart), findsOneWidget);
    expect(find.text('Total pengeluaran'), findsOneWidget);
    expect(find.textContaining(RegExp(r'^\d+ kategori$')), findsOneWidget);

    // Three named periods plus the separate custom trigger, and the direction pair above them.
    expect(find.text('Bulan Ini'), findsOneWidget);
    expect(find.text('Pemasukan'), findsOneWidget);
    expect(find.text('Pilih tanggal'), findsOneWidget);
    expect(find.text('Prioritas Hemat'), findsOneWidget);
    expect(find.text('Lihat kategori yang perlu dihemat'), findsOneWidget);
  }, timeout: const Timeout(Duration(seconds: 90)));

  testWidgets('switching to Pemasukan shows the income total grouped by wallet', (
    tester,
  ) async {
    await pumpCaquApp(tester, withSamples: true);
    await openLaporan(tester);

    await tester.tap(find.text('Pemasukan'));
    await tester.pumpAndSettle();

    expect(find.text('Total pemasukan'), findsOneWidget);
    expect(find.textContaining('dompet'), findsWidgets);
    expect(find.byType(ReportDonutChart), findsOneWidget);
  }, timeout: const Timeout(Duration(seconds: 90)));

  testWidgets('the period segments stay pinned while the report scrolls', (tester) async {
    await pumpCaquApp(tester, withSamples: true);
    await openLaporan(tester);

    final period = find.text('Bulan Ini');
    final before = tester.getTopLeft(period).dy;

    final list = find.descendant(
      of: find.byType(LaporanScreen),
      matching: find.byType(ListView),
    );
    await tester.drag(list, const Offset(0, -300));
    await tester.pumpAndSettle();

    final scrollable = tester.state<ScrollableState>(
      find.descendant(of: list, matching: find.byType(Scrollable)),
    );
    expect(scrollable.position.pixels, greaterThan(0));
    expect(find.text('Bulan Ini'), findsOneWidget);
    expect(tester.getTopLeft(period).dy, before);
  }, timeout: const Timeout(Duration(seconds: 90)));

  testWidgets(
    'Pilih tanggal opens the range picker and closing it returns to the report',
    (tester) async {
      await pumpCaquApp(tester, withSamples: true);
      await openLaporan(tester);

      await tester.tap(find.text('Pilih tanggal'));
      await tester.pumpAndSettle();

      expect(find.text('Pilih rentang laporan'), findsOneWidget);
      expect(find.text('Terapkan'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      expect(find.byType(LaporanScreen), findsOneWidget);
      expect(find.byType(ReportDonutChart), findsOneWidget);
    },
    timeout: const Timeout(Duration(seconds: 90)),
  );
}
