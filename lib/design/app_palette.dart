import 'package:flutter/material.dart';

import 'app_colors.dart';

/// The sheet tokens resolved for one brightness.
///
/// `AppColors` keeps the canonical light values for storage, seeds, and anything without a
/// [BuildContext]. Everything that paints reads through [BrightnessPalette] instead, so the
/// same call site serves both modes. The brand canvas is intentionally absent: it is identical
/// in both modes and keeps reading `AppColors` directly.
@immutable
class AppPalette {
  const AppPalette({
    required this.sheet,
    required this.sheetElevated,
    required this.hairline,
    required this.textPrimary,
    required this.textSecondary,
    required this.navActive,
    required this.navInactive,
    required this.inactiveNavOpacity,
    required this.inputBorder,
    required this.focusBorder,
    required this.incomePositive,
    required this.expenseNegative,
    required this.error,
    required this.focusForeground,
    required this.snackbarBackground,
    required this.snackbarText,
    required this.snackbarAction,
    required this.cardShadow,
    required this.navShadow,
    required this.navGlass,
    required this.navActiveFill,
    required this.segmentTrack,
    required this.categoryMakanan,
    required this.categoryBelanja,
    required this.categoryTransport,
    required this.categoryHiburan,
    required this.categoryTagihan,
    required this.categoryKesehatan,
    required this.categoryPendidikan,
    required this.categoryLainnya,
  });

  static const light = AppPalette(
    sheet: AppColors.sheet,
    sheetElevated: AppColors.sheetElevated,
    hairline: AppColors.hairline,
    textPrimary: AppColors.textPrimary,
    textSecondary: AppColors.textSecondary,
    navActive: AppColors.navActive,
    navInactive: AppColors.navInactive,
    inactiveNavOpacity: 0.85,
    inputBorder: AppColors.inputBorder,
    focusBorder: AppColors.brand,
    incomePositive: AppColors.incomePositive,
    expenseNegative: AppColors.expenseNegative,
    error: AppColors.expenseNegative,
    focusForeground: AppColors.onBrand,
    snackbarBackground: AppColors.snackbarBackground,
    snackbarText: AppColors.snackbarText,
    snackbarAction: AppColors.snackbarAction,
    cardShadow: AppColors.cardShadow,
    navShadow: AppColors.navShadow,
    navGlass: AppColors.navGlass,
    navActiveFill: AppColors.navActiveFill,
    segmentTrack: Color(0x140F172A),
    categoryMakanan: AppColors.categoryMakanan,
    categoryBelanja: AppColors.categoryBelanja,
    categoryTransport: AppColors.categoryTransport,
    categoryHiburan: AppColors.categoryHiburan,
    categoryTagihan: AppColors.categoryTagihan,
    categoryKesehatan: AppColors.categoryKesehatan,
    categoryPendidikan: AppColors.categoryPendidikan,
    categoryLainnya: AppColors.categoryLainnya,
  );

  static const dark = AppPalette(
    sheet: Color(0xFF0F172A),
    sheetElevated: Color(0xFF1E293B),
    hairline: Color(0xFF334155),
    textPrimary: Color(0xFFF1F5F9),
    textSecondary: Color(0xFF94A3B8),
    navActive: Color(0xFF2DD4BF),
    navInactive: Color(0xFF94A3B8),
    inactiveNavOpacity: 0.9,
    inputBorder: Color(0xFF94A3B8),
    focusBorder: Color(0xFF2DD4BF),
    incomePositive: Color(0xFF4ADE80),
    expenseNegative: Color(0xFFF87171),
    error: Color(0xFFF87171),
    focusForeground: Color(0xFF0F172A),
    snackbarBackground: Color(0xFF1E293B),
    snackbarText: Color(0xFFF8FAFC),
    snackbarAction: Color(0xFF2DD4BF),
    cardShadow: BoxShadow(color: Color(0x73000000), blurRadius: 8, offset: Offset(0, 2)),
    navShadow: BoxShadow(color: Color(0xA6000000), blurRadius: 24, offset: Offset(0, 10)),
    navGlass: Color(0x991E293B),
    navActiveFill: Color(0x332DD4BF),
    segmentTrack: Color(0x1FFFFFFF),
    categoryMakanan: AppColors.categoryMakanan,
    categoryBelanja: AppColors.categoryBelanja,
    categoryTransport: AppColors.categoryTransport,
    categoryHiburan: AppColors.categoryHiburan,
    categoryTagihan: AppColors.categoryTagihan,
    categoryKesehatan: AppColors.categoryKesehatan,
    categoryPendidikan: AppColors.categoryPendidikan,
    categoryLainnya: AppColors.categoryLainnya,
  );

  final Color sheet;
  final Color sheetElevated;
  final Color hairline;
  final Color textPrimary;
  final Color textSecondary;
  final Color navActive;
  final Color navInactive;
  final double inactiveNavOpacity;
  final Color inputBorder;
  final Color focusBorder;
  final Color incomePositive;
  final Color expenseNegative;
  final Color error;
  final Color focusForeground;
  final Color snackbarBackground;
  final Color snackbarText;
  final Color snackbarAction;
  final BoxShadow cardShadow;
  final BoxShadow navShadow;
  final Color navGlass;
  final Color navActiveFill;
  final Color segmentTrack;
  final Color categoryMakanan;
  final Color categoryBelanja;
  final Color categoryTransport;
  final Color categoryHiburan;
  final Color categoryTagihan;
  final Color categoryKesehatan;
  final Color categoryPendidikan;
  final Color categoryLainnya;
}

extension BrightnessPalette on BuildContext {
  AppPalette get palette =>
      Theme.of(this).brightness == Brightness.dark ? AppPalette.dark : AppPalette.light;
}
