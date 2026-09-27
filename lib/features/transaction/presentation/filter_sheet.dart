import 'package:caqu/design/app_colors.dart';
import 'package:caqu/design/app_spacing.dart';
import 'package:caqu/design/app_text_styles.dart';
import 'package:caqu/features/category/presentation/category_providers.dart';
import 'package:caqu/features/transaction/domain/transaction.dart';
import 'package:caqu/features/transaction/domain/transaction_filter.dart';
import 'package:caqu/widgets/dark_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Category, type, and period in one place, returned as a whole [TransactionFilter].
///
/// The applied filter lives in `transactionFilterProvider`. This holds a copy only while it is
/// open and seeded from the applied value, so reopening shows the current state rather than
/// blanks — a sheet that keeps its own permanent copy is how the chip row and the list start
/// disagreeing.
///
/// The applied values are replaced wholesale on apply, not merged: a sheet's "Semua" has to be
/// able to clear a narrower previous value, and a merge cannot express "unset this".
///
/// Under [features/transaction/presentation] rather than `widgets/` because it round-trips a
/// domain type, and `widgets/` imports nothing from `features/`.
class FilterSheet extends ConsumerStatefulWidget {
  const FilterSheet({required this.applied, required this.onApply, super.key});

  final TransactionFilter applied;
  final void Function(TransactionFilter) onApply;

  @override
  ConsumerState<FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends ConsumerState<FilterSheet> {
  late int? _kategoriId;
  late TransactionType? _tipe;
  late DateTime? _from;
  late DateTime? _to;
  late TransactionPeriod _period;

  @override
  void initState() {
    super.initState();
    _kategoriId = widget.applied.kategoriId;
    _tipe = widget.applied.tipe;
    _from = widget.applied.from;
    _to = widget.applied.to;
    _period = periodLabelFor(widget.applied) ?? TransactionPeriod.semua;
  }

  @override
  Widget build(BuildContext context) {
    return DarkSheet(
      headerHeight: 0,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSizes.screenPadding,
            AppSpacing.xl,
            AppSizes.screenPadding,
            AppSpacing.xl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Filter', style: AppTextStyles.displayHeading),
              const SizedBox(height: AppSpacing.xl),
              _label('Periode'),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final period in TransactionPeriod.values)
                    _OptionChip(
                      label: labelForPeriod(period),
                      selected: _period == period,
                      onTap: () => setState(() {
                        _period = period;
                        final range = TransactionFilter.forPeriod(period);
                        _from = range.from;
                        _to = range.to;
                      }),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              _label('Tipe'),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  _OptionChip(
                    label: 'Semua',
                    selected: _tipe == null,
                    onTap: () => setState(() => _tipe = null),
                  ),
                  for (final type in const [
                    TransactionType.expense,
                    TransactionType.income,
                  ])
                    _OptionChip(
                      label: type.isIncome ? 'Pemasukan' : 'Pengeluaran',
                      selected: _tipe == type,
                      onTap: () => setState(() => _tipe = type),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              _label('Kategori'),
              const SizedBox(height: AppSpacing.sm),
              ref
                  .watch(categoryListProvider)
                  .when(
                    loading: () => const _CategorySkeleton(),
                    error: (error, stack) => _CategoryFailure(
                      onRetry: () => ref.invalidate(categoryListProvider),
                    ),
                    data: (categories) => Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        _OptionChip(
                          label: 'Semua',
                          selected: _kategoriId == null,
                          onTap: () => setState(() => _kategoriId = null),
                        ),
                        for (final category in categories)
                          _OptionChip(
                            label: category.nama,
                            selected: _kategoriId == category.id,
                            onTap: () => setState(() => _kategoriId = category.id),
                          ),
                      ],
                    ),
                  ),
              const SizedBox(height: AppSpacing.xxl),
              Row(
                children: [
                  Expanded(child: _ResetButton(onPressed: _applyReset)),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: _ApplyButton(onPressed: _apply)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _apply() {
    widget.onApply(
      widget.applied.copyWith(
        kategoriId: _kategoriId,
        clearCategory: _kategoriId == null,
        tipe: _tipe,
        clearType: _tipe == null,
        from: _from,
        clearFrom: _from == null,
        to: _to,
        clearTo: _to == null,
      ),
    );
    Navigator.of(context).pop();
  }

  /// Reset keeps the current period and the search term. A user who opened this from a list they
  /// had already searched would read a cleared search as the filter having done nothing.
  void _applyReset() {
    final base = TransactionFilter.forPeriod(_period);
    widget.onApply(
      base.copyWith(search: widget.applied.search, sort: widget.applied.sort),
    );
    Navigator.of(context).pop();
  }
}

Widget _label(String text) => Text(text, style: AppTextStyles.titleMedium);

class _CategorySkeleton extends StatelessWidget {
  const _CategorySkeleton();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < 3; i++) ...[
          if (i > 0) const SizedBox(width: AppSpacing.sm),
          Container(
            width: 72,
            height: AppSizes.minTouchTarget,
            decoration: BoxDecoration(
              color: AppColors.darkSheetElevated,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
          ),
        ],
      ],
    );
  }
}

class _CategoryFailure extends StatelessWidget {
  const _CategoryFailure({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Kategori gagal dimuat',
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textOnDarkSecondary,
            ),
          ),
        ),
        TextButton(
          onPressed: onRetry,
          style: TextButton.styleFrom(foregroundColor: AppColors.peachBackground),
          child: const Text('Coba lagi'),
        ),
      ],
    );
  }
}

class _OptionChip extends StatelessWidget {
  const _OptionChip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: Container(
          constraints: const BoxConstraints(minHeight: AppSizes.minTouchTarget),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          decoration: BoxDecoration(
            color: selected ? AppColors.peachBackground : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(
              color: selected ? AppColors.peachBackground : AppColors.hairline,
            ),
          ),
          child: Text(
            label,
            style: AppTextStyles.bodyMedium.copyWith(
              color: selected
                  ? AppColors.textOnPeachPrimary
                  : AppColors.textOnDarkSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _ApplyButton extends StatelessWidget {
  const _ApplyButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.peachBackground,
        foregroundColor: AppColors.textOnPeachPrimary,
        minimumSize: const Size.fromHeight(AppSizes.minTouchTarget),
      ),
      child: const Text('Terapkan'),
    );
  }
}

class _ResetButton extends StatelessWidget {
  const _ResetButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.textOnDarkPrimary,
        side: const BorderSide(color: AppColors.hairline),
        minimumSize: const Size.fromHeight(AppSizes.minTouchTarget),
      ),
      child: const Text('Reset'),
    );
  }
}
