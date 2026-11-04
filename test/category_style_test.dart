import 'package:caqu/design/app_colors.dart';
import 'package:caqu/design/app_theme.dart';
import 'package:caqu/design/category_style.dart';
import 'package:caqu/features/report/domain/category_breakdown.dart';
import 'package:caqu/features/report/presentation/breakdown_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

double contrast(Color a, Color b) {
  final l1 = a.computeLuminance();
  final l2 = b.computeLuminance();
  return (l1 > l2 ? l1 : l2 + 0.05) / (l1 > l2 ? l2 : l1 + 0.05);
}

void main() {
  group('ink turunan kategori', () {
    testWidgets('setiap seed lolos >= 4.5:1 dalam terang', (tester) async {
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.build(Brightness.light), home: const SizedBox()),
      );
      final context = tester.element(find.byType(SizedBox));
      for (final entry in seedCategoryStyles.entries) {
        final style = entry.value;
        final ratio = contrast(style.ink(context), style.tiledBackground(context));
        expect(ratio, greaterThanOrEqualTo(4.5), reason: entry.key);
      }
    });

    testWidgets('setiap seed lolos >= 4.5:1 dalam gelap', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(Brightness.light),
          darkTheme: AppTheme.build(Brightness.dark),
          themeMode: ThemeMode.dark,
          home: const SizedBox(),
        ),
      );
      final context = tester.element(find.byType(SizedBox));
      for (final entry in seedCategoryStyles.entries) {
        final style = entry.value;
        final ratio = contrast(style.ink(context), style.tiledBackground(context));
        expect(ratio, greaterThanOrEqualTo(4.5), reason: entry.key);
      }
    });

    test('nilai warna DB tidak berubah (tanpa migrasi)', () {
      expect(styleMakanan.color, AppColors.categoryMakanan);
      expect(styleBelanja.color, AppColors.categoryBelanja);
      expect(styleTransport.color, AppColors.categoryTransport);
      expect(styleHiburan.color, AppColors.categoryHiburan);
      expect(styleTagihan.color, AppColors.categoryTagihan);
      expect(styleTempatTinggal.color, AppColors.categoryTagihan);
      expect(styleKesehatan.color, AppColors.categoryKesehatan);
      expect(stylePendidikan.color, AppColors.categoryPendidikan);
      expect(styleLainnya.color, AppColors.categoryLainnya);
    });

    test('color 0 jatuh ke uncategorisedStyle', () {
      const row = CategoryBreakdown(
        kategoriId: null,
        nama: 'Tanpa Kategori',
        iconCode: 0,
        colorValue: 0,
        total: 1000,
      );
      expect(identical(breakdownStyle(row), uncategorisedStyle), isTrue);
    });
  });
}
