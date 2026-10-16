import 'package:caqu/design/app_colors.dart';
import 'package:caqu/design/app_theme.dart';
import 'package:caqu/widgets/category_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_app.dart';

/// Dompet and Laporan used to share `textPrimary`, which left half the Home grid flat
/// grey. They now carry the Transport blue and Hiburan purple, and the glyph is the
/// `ink` adjustment rather than the raw colour because the raw pair only manages 1.95
/// and 2.30:1 on its own tint in the light mode.
void main() {
  setUp(setUpWidgetTest);

  testWidgets('Dompet is blue and Laporan is purple, not the flat textPrimary', (
    tester,
  ) async {
    await pumpCaquApp(tester);

    final dompet = tester.widget<CategoryTile>(
      find.widgetWithText(CategoryTile, 'Dompet'),
    );
    final laporan = tester.widget<CategoryTile>(
      find.widgetWithText(CategoryTile, 'Laporan'),
    );

    expect(dompet.accent, AppColors.categoryTransport);
    expect(laporan.accent, AppColors.categoryHiburan);
  }, timeout: const Timeout(Duration(seconds: 90)));

  for (final brightness in Brightness.values) {
    testWidgets(
      'icon on chip clears 4.5:1 in ${brightness.name} for all four Home accents',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.build(brightness),
            home: const Scaffold(
              body: Row(
                children: [
                  CategoryTile(
                    icon: Icons.arrow_upward,
                    accent: AppColors.expenseNegative,
                    label: 'Pengeluaran',
                    onTap: _noop,
                  ),
                  CategoryTile(
                    icon: Icons.arrow_downward,
                    accent: AppColors.incomePositive,
                    label: 'Pemasukan',
                    onTap: _noop,
                  ),
                  CategoryTile(
                    icon: Icons.account_balance_wallet,
                    accent: AppColors.categoryTransport,
                    label: 'Dompet',
                    onTap: _noop,
                  ),
                  CategoryTile(
                    icon: Icons.bar_chart,
                    accent: AppColors.categoryHiburan,
                    label: 'Laporan',
                    onTap: _noop,
                  ),
                ],
              ),
            ),
          ),
        );

        for (final label in ['Pengeluaran', 'Pemasukan', 'Dompet', 'Laporan']) {
          final tile = find.widgetWithText(CategoryTile, label);
          final icon = tester.widget<Icon>(
            find.descendant(of: tile, matching: find.byType(Icon)),
          );
          final chip = tester
              .widgetList<Container>(
                find.descendant(of: tile, matching: find.byType(Container)),
              )
              .map((c) => c.decoration)
              .whereType<BoxDecoration>()
              .singleWhere((d) => d.borderRadius == BorderRadius.circular(14));
          expect(
            _contrast(icon.color!, chip.color!),
            greaterThanOrEqualTo(4.5),
            reason: '$label icon on chip in ${brightness.name}',
          );
        }
      },
    );
  }
}

void _noop() {}

double _contrast(Color a, Color b) {
  final l1 = a.computeLuminance();
  final l2 = b.computeLuminance();
  final lighter = l1 > l2 ? l1 : l2;
  final darker = l1 > l2 ? l2 : l1;
  return (lighter + 0.05) / (darker + 0.05);
}
