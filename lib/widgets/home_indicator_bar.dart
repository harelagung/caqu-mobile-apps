import 'package:caqu/design/app_colors.dart';
import 'package:caqu/design/app_spacing.dart';
import 'package:flutter/material.dart';

/// A visual echo of the system gesture bar. Not interactive.
class HomeIndicatorBar extends StatelessWidget {
  const HomeIndicatorBar({this.width = 120, super.key});

  final double width;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.md,
        right: AppSpacing.md,
        bottom: MediaQuery.viewPaddingOf(context).bottom + AppSpacing.sm,
      ),
      child: Center(
        child: Container(
          width: width,
          height: AppSizes.homeIndicatorHeight,
          decoration: BoxDecoration(
            color: AppColors.homeIndicatorBar,
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
        ),
      ),
    );
  }
}
