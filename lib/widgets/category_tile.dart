import 'package:caqu/design/app_palette.dart';
import 'package:caqu/design/app_spacing.dart';
import 'package:caqu/design/app_text_styles.dart';
import 'package:caqu/design/category_style.dart';
import 'package:flutter/material.dart';

/// Home grid tile. The icon chip carries the tile's accent.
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
    final style = CategoryStyle(color: accent, icon: icon);
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.tile),
        boxShadow: [context.palette.cardShadow],
      ),
      child: Material(
        borderRadius: BorderRadius.circular(AppRadius.tile),
        color: context.palette.sheetElevated,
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
                    color: style.tiledBackground(context),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(child: Icon(icon, color: style.ink(context), size: 28)),
                ),
                const Spacer(),
                Text(
                  label,
                  style: AppTextStyles.titleLarge.copyWith(
                    color: context.palette.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
