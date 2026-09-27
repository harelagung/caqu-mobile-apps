import 'package:caqu/core/utils/currency_format.dart';
import 'package:caqu/design/app_colors.dart';
import 'package:caqu/design/app_spacing.dart';
import 'package:caqu/design/app_text_styles.dart';
import 'package:flutter/material.dart';

class MonthlySummaryCard extends StatelessWidget {
  const MonthlySummaryCard({
    required this.periodLabel,
    required this.totalExpense,
    required this.totalIncome,
    super.key,
  });

  final String periodLabel;
  final int totalExpense;
  final int totalIncome;

  @override
  Widget build(BuildContext context) {
    final net = totalIncome - totalExpense;
    final netColor = net >= 0 ? AppColors.incomePositive : AppColors.expenseNegative;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.darkSheetElevated,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            periodLabel,
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textOnDarkSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _Total(
                  label: 'Pengeluaran',
                  amount: totalExpense,
                  color: AppColors.expenseNegative,
                ),
              ),
              Expanded(
                child: _Total(
                  label: 'Pemasukan',
                  amount: totalIncome,
                  color: AppColors.incomePositive,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          const Divider(height: 1, color: AppColors.hairline),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              // The label gives way, the figure does not. A rupiah amount is unreadable when it
              // is clipped, and a label is not: at 393 dp the two together overrun the card by
              // 24 px, which is the width of the smallest phone this ships on.
              Expanded(
                child: Text(
                  'Perubahan bersih',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textOnDarkSecondary,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                formatRupiahSigned(net.abs(), isIncome: net >= 0),
                style: AppTextStyles.amountMedium.copyWith(color: netColor),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Total extends StatelessWidget {
  const _Total({required this.label, required this.amount, required this.color});

  final String label;
  final int amount;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.caption.copyWith(color: AppColors.textOnDarkSecondary),
        ),
        const SizedBox(height: AppSpacing.xs),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            formatRupiah(amount),
            style: AppTextStyles.amountLarge.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}
