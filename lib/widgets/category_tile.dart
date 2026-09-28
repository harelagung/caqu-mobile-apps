import 'package:caqu/design/app_colors.dart';
import 'package:caqu/design/app_spacing.dart';
import 'package:caqu/design/app_text_styles.dart';
import 'package:flutter/material.dart';

/// Home grid tile. The dark tile is what carries the dark accent onto the peach canvas.
///
/// [accent] is passed in rather than read, and it has to be the pair for the surface the tile
/// actually sits on: the peach pair measures 1.5:1 on `darkSheetElevated` and disappears.
class CategoryTile extends StatelessWidget {
  const CategoryTile({
    required this.icon,
    required this.accent,
    required this.label,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final Color accent;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.tile),
        side: const BorderSide(color: AppColors.hairline),
      ),
      color: AppColors.darkSheetElevated,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(child: Icon(icon, color: accent, size: 28)),
              ),
              const Spacer(),
              Text(
                label,
                style: AppTextStyles.titleLarge.copyWith(
                  color: AppColors.textOnDarkPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
