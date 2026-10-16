import 'package:flutter/material.dart';

import 'app_palette.dart';

/// The eleven text styles from DESIGN.md 2.2.
///
/// None of them carry a colour. A screen has exactly one canvas, so the canvas supplies the
/// text colour once at its root through `DefaultTextStyle`, and these supply size and weight.
/// Baking a colour in here is what makes two screens disagree about what "bodyMedium" means.
abstract final class AppTextStyles {
  static const fontFamily = 'Sora';

  static const displayHeading = TextStyle(
    fontFamily: fontFamily,
    fontSize: 26,
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: -0.4,
  );

  static const titleLarge = TextStyle(
    fontFamily: fontFamily,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    height: 1.25,
    letterSpacing: -0.2,
  );

  static const titleMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.3,
  );

  static const bodyLarge = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w500,
    height: 1.35,
  );

  static const bodyMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.4,
  );

  static const bodySmall = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.35,
  );

  static const amountLarge = TextStyle(
    fontFamily: fontFamily,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: -0.3,
  );

  /// The one focal point of the Home brand half. 20 dp is a figure beside other figures; the net
  /// is the number the screen is about, so it is the only thing on it set this large.
  static const amountHero = TextStyle(
    fontFamily: fontFamily,
    fontSize: 44,
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: -0.7,
  );

  /// The Home pair of totals. Its own size rather than a bigger `amountLarge`, because
  /// `amountLarge` has five other callers and only 176.5 dp of width per column here: 20 dp fills
  /// 132 dp, 24 dp fills 158 dp, and 28 dp would not fit at all. See DESIGN.md 2.2.
  static const amountSubtitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: -0.4,
  );

  static const amountMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: -0.1,
  );

  static const caption = TextStyle(
    fontFamily: fontFamily,
    fontSize: 11,
    fontWeight: FontWeight.w400,
    height: 1.3,
  );

  static TextTheme textTheme(Brightness brightness) {
    final palette = brightness == Brightness.dark ? AppPalette.dark : AppPalette.light;
    return const TextTheme(
      displaySmall: displayHeading,
      titleLarge: titleLarge,
      titleMedium: titleMedium,
      bodyLarge: bodyLarge,
      bodyMedium: bodyMedium,
      bodySmall: bodySmall,
      labelSmall: caption,
    ).apply(bodyColor: palette.textPrimary, displayColor: palette.textPrimary);
  }
}
