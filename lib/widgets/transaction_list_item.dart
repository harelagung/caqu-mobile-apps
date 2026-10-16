import 'package:caqu/core/utils/currency_format.dart';
import 'package:caqu/design/app_palette.dart';
import 'package:caqu/design/app_spacing.dart';
import 'package:caqu/design/app_text_styles.dart';
import 'package:caqu/design/category_style.dart';
import 'package:flutter/material.dart';

/// One row in the Riwayat list. A null category is a rendered state, not a missing one — a
/// category delete leaves exactly this behind.
class TransactionListItem extends StatelessWidget {
  const TransactionListItem({
    required this.title,
    required this.amount,
    required this.isIncome,
    this.subtitle,
    this.icon,
    this.accent,
    this.onTap,
    super.key,
  });

  final String title;
  final int amount;
  final bool isIncome;
  final String? subtitle;
  final IconData? icon;
  final Color? accent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tileAccent = accent ?? context.palette.categoryLainnya;
    return Semantics(
      button: onTap != null,
      label:
          '$title, ${subtitle ?? ''}, ${formatRupiahSigned(amount, isIncome: isIncome)}',
      child: InkWell(
        excludeFromSemantics: true,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: AppSizes.listRowMinHeight),
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Row(
            children: [
              _IconTile(icon: icon, accent: tileAccent),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyLarge.copyWith(
                        color: context.palette.textPrimary,
                      ),
                    ),
                    Text(
                      subtitle ?? 'Tanpa Kategori',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: context.palette.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                formatRupiahSigned(amount, isIncome: isIncome),
                style: AppTextStyles.amountMedium.copyWith(
                  color: isIncome
                      ? context.palette.incomePositive
                      : context.palette.expenseNegative,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IconTile extends StatelessWidget {
  const _IconTile({required this.icon, required this.accent});

  final IconData? icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final glyph = icon ?? Icons.help_outline;
    final style = CategoryStyle(color: accent, icon: glyph);
    return Container(
      width: AppSizes.categoryIconTile,
      height: AppSizes.categoryIconTile,
      decoration: BoxDecoration(
        color: style.tiledBackground(context),
        borderRadius: BorderRadius.circular(AppRadius.card / 2),
      ),
      child: Icon(glyph, color: style.ink(context), size: 20),
    );
  }
}
