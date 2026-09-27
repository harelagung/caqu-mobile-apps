import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_spacing.dart';
import 'app_text_styles.dart';

abstract final class AppTheme {
  static ThemeData build() {
    const colorScheme = ColorScheme.dark(
      primary: AppColors.peachBackground,
      onPrimary: AppColors.textOnPeachPrimary,
      secondary: AppColors.peachGradientTop,
      onSecondary: AppColors.textOnPeachPrimary,
      surface: AppColors.darkSheet,
      onSurface: AppColors.textOnDarkPrimary,
      error: AppColors.expenseNegative,
      onError: AppColors.textOnDarkPrimary,
      outline: AppColors.hairline,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.darkSheet,
      textTheme: AppTextStyles.textTheme,
      splashFactory: InkRipple.splashFactory,
      dividerTheme: const DividerThemeData(
        color: AppColors.hairline,
        thickness: 1,
        space: 1,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: AppTextStyles.titleLarge,
        iconTheme: IconThemeData(color: AppColors.textOnDarkPrimary),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: AppColors.darkSheetElevated,
        contentTextStyle: AppTextStyles.bodyMedium,
        actionTextColor: AppColors.peachBackground,
        behavior: SnackBarBehavior.floating,
        elevation: 0,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.darkSheetElevated,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.sheetTop)),
        ),
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: AppColors.darkSheetElevated,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleTextStyle: AppTextStyles.titleMedium,
        contentTextStyle: AppTextStyles.bodyMedium,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.card)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.darkSheetElevated,
        hintStyle: AppTextStyles.bodyMedium.copyWith(
          color: AppColors.textOnDarkSecondary,
        ),
        labelStyle: AppTextStyles.bodyMedium.copyWith(
          color: AppColors.textOnDarkSecondary,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        border: _border(AppColors.hairline, 1),
        enabledBorder: _border(AppColors.hairline, 1),
        focusedBorder: _border(AppColors.peachBackground, 2),
        errorBorder: _border(AppColors.expenseNegative, 1),
        focusedErrorBorder: _border(AppColors.expenseNegative, 2),
      ),
    );
  }

  static OutlineInputBorder _border(Color color, double width) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppRadius.card),
    borderSide: BorderSide(color: color, width: width),
  );
}
