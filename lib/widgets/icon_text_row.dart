import 'package:caqu/design/app_colors.dart';
import 'package:caqu/design/app_spacing.dart';
import 'package:caqu/design/app_text_styles.dart';
import 'package:flutter/material.dart';

/// An icon beside a line of text on the dark canvas, for the sheets that explain rather than
/// collect input. Feature-agnostic on purpose: it takes its text as a parameter.
class IconTextRow extends StatelessWidget {
  const IconTextRow({required this.icon, required this.text, this.color, super.key});

  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color ?? AppColors.peachBackground, size: 20),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              text,
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textOnDarkPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
