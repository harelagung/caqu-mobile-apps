import 'package:flutter/material.dart';

abstract final class AppColors {
  // ── Mode A: peach canvas ──
  static const peachBackground = Color(0xFFF3A968);
  static const peachGradientTop = Color(0xFFF7BE87);
  static const peachGradientBottom = Color(0xFFEF9A56);
  static const searchBarSurface = Color(0xFFFFFFFF);
  static const searchBarHairline = Color(0x1A000000);

  static const textOnPeachPrimary = Color(0xFF1A1A1A);
  static const textOnPeachSecondary = Color(0xFF3D3D3D);
  static const navActiveOnPeach = Color(0xFF1A1A1A);
  static const navInactiveOnPeach = Color(0xFF6B4A2E);

  // ── Mode B: dark sheet ──
  static const darkSheet = Color(0xFF161616);
  static const darkSheetElevated = Color(0xFF1F1F1F);
  static const hairline = Color(0xFF3A3A3A);
  static const textOnDarkPrimary = Color(0xFFFFFFFF);
  static const textOnDarkSecondary = Color(0xFF9C9C9C);
  static const navActiveOnDark = Color(0xFFFFFFFF);
  static const navInactiveOnDark = Color(0xFF6E6E6E);
  static const homeIndicatorBar = Color(0xFFFFFFFF);

  // ── Semantic amount colours, one pair per canvas ──
  //
  // The peach variants are not the dark ones darkened. incomePositive on peach is
  // 1.98:1 and expenseNegative on peach is 1.54:1, both unreadable. See DESIGN.md 2.1.
  static const incomePositive = Color(0xFF3DD16A);
  static const expenseNegative = Color(0xFFFF5C5C);
  static const incomeOnPeach = Color(0xFF0A4325);
  static const expenseOnPeach = Color(0xFF632C1D);
  static const neutralAmount = Color(0xFFFFFFFF);

  // ── Category colours ──
  //
  // Used as the icon colour over an 18% tint of themselves. Every one clears 4.0:1
  // against its own tile. See CategoryStyle.tiledBackground and DESIGN.md 3.1.
  static const categoryMakanan = Color(0xFFEAAF7B);
  static const categoryBelanja = Color(0xFFE07871);
  static const categoryTransport = Color(0xFF58BAE4);
  static const categoryHiburan = Color(0xFFC985E0);
  static const categoryTagihan = Color(0xFFEAD653);
  static const categoryKesehatan = Color(0xFF62DAC2);
  static const categoryPendidikan = Color(0xFF9586DF);
  static const categoryLainnya = Color(0xFF9B9B9B);

  static const peachCanvasGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [peachGradientTop, peachGradientBottom],
  );
}

/// Which canvas a state widget is sitting on. Home is the only screen on peach; everything else
/// is on the dark sheet, so the three shared state widgets need to know rather than assume.
enum StateCanvas { dark, peach }

/// The five roles the state widgets need, resolved per canvas. Passing the canvas in is the same
/// rule `ConfirmDialog` follows for its destructive colour: the tokens differ per canvas and an
/// ambient theme read is how one of the two ends up wrong. See `DESIGN.md` §2.1.
extension StateCanvasTokens on StateCanvas {
  Color get primaryText => this == StateCanvas.dark
      ? AppColors.textOnDarkPrimary
      : AppColors.textOnPeachPrimary;

  Color get secondaryText => this == StateCanvas.dark
      ? AppColors.textOnDarkSecondary
      : AppColors.textOnPeachSecondary;

  /// The one colour that has to read as an accent on either canvas. Peach on dark, near-black on
  /// peach, because `peachBackground` on `peachBackground` is nothing at all.
  Color get accent =>
      this == StateCanvas.dark ? AppColors.peachBackground : AppColors.textOnPeachPrimary;

  Color get onAccent =>
      this == StateCanvas.dark ? AppColors.textOnPeachPrimary : AppColors.peachBackground;

  Color get danger =>
      this == StateCanvas.dark ? AppColors.expenseNegative : AppColors.expenseOnPeach;
}
