import 'package:caqu/design/app_colors.dart';
import 'package:caqu/design/app_spacing.dart';
import 'package:caqu/design/app_text_styles.dart';
import 'package:flutter/material.dart';

/// White pill on peach. The hairline is what keeps the bar's edge visible against a background
/// that is itself warm and close in value.
class TransactionSearchBar extends StatelessWidget {
  const TransactionSearchBar({
    required this.controller,
    required this.trailing,
    this.onSubmitted,
    super.key,
  });

  final TextEditingController controller;
  final Widget trailing;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.searchBarSurface,
        borderRadius: BorderRadius.circular(AppRadius.searchBar),
        border: Border.all(color: AppColors.searchBarHairline),
      ),
      child: Row(
        children: [
          const Icon(Icons.search, color: AppColors.textOnPeachPrimary, size: 20),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: TextField(
              controller: controller,
              onSubmitted: onSubmitted,
              textInputAction: TextInputAction.search,
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textOnPeachPrimary,
              ),
              cursorColor: AppColors.textOnPeachPrimary,
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                // The app-wide inputDecorationTheme fills every field with darkSheetElevated. Left
                // to inherit it, that fill paints over the white pill and leaves only a hairline
                // rim, which is the one thing DESIGN.md §2.1 rules out for this bar.
                filled: false,
                hintText: 'Cari transaksi...',
                hintStyle: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textOnPeachSecondary,
                ),
              ),
            ),
          ),
          trailing,
        ],
      ),
    );
  }
}
