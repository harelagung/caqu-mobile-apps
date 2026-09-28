import 'package:caqu/design/app_colors.dart';
import 'package:caqu/design/app_spacing.dart';
import 'package:caqu/design/app_text_styles.dart';
import 'package:flutter/material.dart';

class SettingsMenuTile extends StatelessWidget {
  const SettingsMenuTile({
    required this.icon,
    required this.label,
    this.onTap,
    this.showChevron = true,
    this.dotColor,
    this.trailingLabel,
    this.trailing,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  /// A dot with no unread state behind it is decoration. v1 has none, so this stays null.
  final bool showChevron;
  final Color? dotColor;

  /// Takes the trailing slot instead of the chevron, for a row that exists but is not wired up
  /// yet. A chevron on a row that does nothing is a promise the screen cannot keep.
  final String? trailingLabel;

  /// A control the row owns, for a row that is a switch rather than a navigation step. Wins over
  /// the chevron, which would otherwise promise a destination this row does not have.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      label: label,
      child: InkWell(
        excludeFromSemantics: true,
        onTap: onTap,
        child: SizedBox(
          height: AppSizes.menuRowHeight,
          child: Row(
            children: [
              Icon(icon, color: AppColors.textOnDarkSecondary, size: 22),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  label,
                  style: AppTextStyles.bodyLarge.copyWith(
                    color: AppColors.textOnDarkPrimary,
                  ),
                ),
              ),
              if (trailing != null)
                trailing!
              else if (trailingLabel != null)
                Text(
                  trailingLabel!,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textOnDarkSecondary,
                  ),
                )
              else if (dotColor != null)
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: dotColor),
                )
              else if (showChevron)
                const Icon(
                  Icons.chevron_right,
                  color: AppColors.textOnDarkSecondary,
                  size: 22,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
