import 'package:caqu/design/app_colors.dart';
import 'package:caqu/design/app_spacing.dart';
import 'package:caqu/design/app_text_styles.dart';
import 'package:caqu/features/transaction/domain/transaction_filter.dart';
import 'package:caqu/widgets/dark_sheet.dart';
import 'package:flutter/material.dart';

/// Pick one [TransactionSort] and return it. Applies immediately on tap — a sort with its own
/// confirm button is two taps for one decision, and the list underneath reorders either way.
class SortSheet extends StatelessWidget {
  const SortSheet({required this.applied, required this.onApply, super.key});

  final TransactionSort applied;
  final void Function(TransactionSort) onApply;

  static const _options = [
    (TransactionSort.terbaru, Icons.arrow_downward, 'Terbaru ke terlama'),
    (TransactionSort.terlama, Icons.arrow_upward, 'Terlama ke terbaru'),
    (TransactionSort.terbesar, Icons.trending_up, 'Nominal tertinggi dulu'),
    (TransactionSort.terkecil, Icons.trending_down, 'Nominal terendah dulu'),
  ];

  @override
  Widget build(BuildContext context) {
    return DarkSheet(
      headerHeight: 0,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSizes.screenPadding,
            AppSpacing.xl,
            AppSizes.screenPadding,
            AppSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Urutkan', style: AppTextStyles.displayHeading),
              const SizedBox(height: AppSpacing.lg),
              for (final (sort, icon, label) in _options)
                _SortRow(
                  label: label,
                  icon: icon,
                  selected: sort == applied,
                  onTap: () {
                    onApply(sort);
                    Navigator.of(context).pop();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SortRow extends StatelessWidget {
  const _SortRow({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: Container(
          constraints: const BoxConstraints(minHeight: AppSizes.menuRowHeight),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Row(
            children: [
              Icon(
                icon,
                size: 20,
                color: selected
                    ? AppColors.peachBackground
                    : AppColors.textOnDarkSecondary,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  label,
                  style: AppTextStyles.bodyLarge.copyWith(
                    color: selected
                        ? AppColors.textOnDarkPrimary
                        : AppColors.textOnDarkSecondary,
                  ),
                ),
              ),
              if (selected)
                const Icon(Icons.check, size: 20, color: AppColors.peachBackground),
            ],
          ),
        ),
      ),
    );
  }
}
