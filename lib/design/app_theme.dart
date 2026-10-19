import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_palette.dart';
import 'app_spacing.dart';
import 'app_text_styles.dart';

abstract final class AppTheme {
  static ThemeData build(Brightness brightness) {
    final palette = brightness == Brightness.dark ? AppPalette.dark : AppPalette.light;
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: palette.focusBorder,
      onPrimary: palette.focusForeground,
      secondary: AppColors.brandBackground,
      onSecondary: AppColors.textOnBrandPrimary,
      surface: palette.sheet,
      onSurface: palette.textPrimary,
      error: palette.error,
      onError: palette.snackbarText,
      outline: palette.hairline,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: palette.sheet,
      textTheme: AppTextStyles.textTheme(brightness),
      splashFactory: InkRipple.splashFactory,
      dividerTheme: DividerThemeData(color: palette.hairline, thickness: 1, space: 1),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: AppTextStyles.titleLarge.copyWith(color: palette.textPrimary),
        iconTheme: IconThemeData(color: palette.textPrimary),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: palette.snackbarBackground,
        contentTextStyle: AppTextStyles.bodyMedium.copyWith(color: palette.snackbarText),
        actionTextColor: palette.snackbarAction,
        behavior: SnackBarBehavior.floating,
        elevation: 0,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.sheetElevated,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.sheetTop)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.sheetElevated,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleTextStyle: AppTextStyles.titleMedium.copyWith(color: palette.textPrimary),
        contentTextStyle: AppTextStyles.bodyMedium.copyWith(color: palette.textPrimary),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.card)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.sheetElevated,
        hintStyle: AppTextStyles.bodyMedium.copyWith(color: palette.textSecondary),
        labelStyle: AppTextStyles.bodyMedium.copyWith(color: palette.textSecondary),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        border: _border(palette.inputBorder, 1),
        enabledBorder: _border(palette.inputBorder, 1),
        focusedBorder: _border(palette.focusBorder, 2),
        errorBorder: _border(palette.error, 1),
        focusedErrorBorder: _border(palette.error, 2),
      ),
    );
  }

  static OutlineInputBorder _border(Color color, double width) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppRadius.card),
    borderSide: BorderSide(color: color, width: width),
  );
}
