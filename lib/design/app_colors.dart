import 'package:flutter/material.dart';

import 'app_palette.dart';

abstract final class AppColors {
  static const brandGradientTop = Color(0xFF5EEAD4);
  static const brandGradientBottom = Color(0xFF2DD4BF);
  static const brandBackground = Color(0xFF2DD4BF);
  static const brand = Color(0xFF0F766E);
  static const onBrand = Color(0xFFFFFFFF);

  static const textOnBrandPrimary = Color(0xFF0F172A);
  static const textOnBrandSecondary = Color(0xFF134E4A);
  static const segmentTrackOnBrand = Color(0x1FFFFFFF);

  static const sheet = Color(0xFFF8FAFC);
  static const sheetElevated = Color(0xFFFFFFFF);
  static const hairline = Color(0xFFE2E8F0);
  static const textPrimary = Color(0xFF0F172A);
  static const textSecondary = Color(0xFF475569);
  static const navActive = Color(0xFF0F766E);
  static const navInactive = Color(0xFF64748B);
  static const inputBorder = Color(0xFF64748B);

  static const incomePositive = Color(0xFF15803D);
  static const expenseNegative = Color(0xFFB91C1C);
  static const incomeOnBrand = Color(0xFF064E3B);
  static const expenseOnBrand = Color(0xFF7F1D1D);

  static const snackbarBackground = Color(0xFF0F172A);
  static const snackbarText = Color(0xFFFFFFFF);
  static const snackbarAction = Color(0xFF2DD4BF);

  static const categoryMakanan = Color(0xFFEAAF7B);
  static const categoryBelanja = Color(0xFFE07871);
  static const categoryTransport = Color(0xFF58BAE4);
  static const categoryHiburan = Color(0xFFC985E0);
  static const categoryTagihan = Color(0xFFEAD653);
  static const categoryKesehatan = Color(0xFF62DAC2);
  static const categoryPendidikan = Color(0xFF9586DF);
  static const categoryLainnya = Color(0xFF9B9B9B);

  static const brandCanvasGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [brandGradientTop, brandGradientBottom],
  );

  static const cardShadow = BoxShadow(
    color: Color(0x140F172A),
    blurRadius: 8,
    offset: Offset(0, 2),
  );

  static const navGlass = Color(0xB3FFFFFF);

  static const navShadow = BoxShadow(
    color: Color(0x330F172A),
    blurRadius: 24,
    offset: Offset(0, 10),
  );

  static const navActiveFill = Color(0x1F0F766E);
}

enum StateCanvas { sheet, brand }

extension StateCanvasTokens on StateCanvas {
  Color primaryText(BuildContext context) => this == StateCanvas.sheet
      ? context.palette.textPrimary
      : AppColors.textOnBrandPrimary;

  Color secondaryText(BuildContext context) => this == StateCanvas.sheet
      ? context.palette.textSecondary
      : AppColors.textOnBrandSecondary;

  Color accent(BuildContext context) => this == StateCanvas.sheet
      ? context.palette.focusBorder
      : AppColors.textOnBrandPrimary;

  Color onAccent(BuildContext context) {
    if (this == StateCanvas.brand) return AppColors.brandGradientTop;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return dark ? AppColors.textOnBrandPrimary : AppColors.onBrand;
  }

  Color danger(BuildContext context) => this == StateCanvas.sheet
      ? context.palette.expenseNegative
      : AppColors.expenseOnBrand;
}
