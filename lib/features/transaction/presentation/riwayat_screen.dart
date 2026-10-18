import 'package:caqu/core/utils/date_format.dart';
import 'package:caqu/design/app_colors.dart';
import 'package:caqu/design/app_palette.dart';
import 'package:caqu/design/app_spacing.dart';
import 'package:caqu/design/app_text_styles.dart';
import 'package:caqu/design/category_style.dart';
import 'package:caqu/features/category/presentation/category_providers.dart';
import 'package:caqu/features/report/presentation/report_providers.dart';
import 'package:caqu/features/transaction/domain/transaction.dart';
import 'package:caqu/features/transaction/domain/transaction_filter.dart';
import 'package:caqu/features/transaction/presentation/filter_sheet.dart';
import 'package:caqu/features/transaction/presentation/sort_sheet.dart';
import 'package:caqu/features/transaction/presentation/transaction_detail_screen.dart';
import 'package:caqu/features/transaction/presentation/transaction_form_screen.dart';
import 'package:caqu/features/transaction/presentation/transaction_providers.dart';
import 'package:caqu/widgets/app_bottom_nav_bar.dart';
import 'package:caqu/widgets/empty_state.dart';
import 'package:caqu/widgets/error_state.dart';
import 'package:caqu/widgets/monthly_summary_card.dart';
import 'package:caqu/widgets/period_chip.dart';
import 'package:caqu/widgets/sheet_screen.dart';
import 'package:caqu/widgets/transaction_list_item.dart';
import 'package:caqu/widgets/undo_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_slidable/flutter_slidable.dart';

/// The full transaction list. Reads the one shared filter, so the period chip, the summary card,
/// and the rows cannot disagree about what period is on screen.
class RiwayatScreen extends ConsumerWidget {
  const RiwayatScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(transactionFilterProvider);
    return Stack(
      children: [
        SheetScreen(
          title: 'Riwayat',
          actions: [
            _HeaderAction(
              icon: Icons.filter_list,
              label: 'Filter',
              onPressed: () => _openFilter(context, ref, filter),
            ),
            _HeaderAction(
              icon: Icons.swap_vert,
              label: 'Urutkan',
              onPressed: () => _openSort(context, ref, filter),
            ),
          ],
          child: _Body(filter: filter),
        ),
        Positioned(
          right: AppSizes.screenPadding,
          bottom: navBarClearance(context) + AppSpacing.sm,
          child: _AddButton(onPressed: () => _openForm(context)),
        ),
      ],
    );
  }

  void _openForm(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const TransactionFormScreen()));
  }

  void _openFilter(BuildContext context, WidgetRef ref, TransactionFilter filter) {
    Navigator.of(context)
        .push<void>(
          MaterialPageRoute<void>(
            fullscreenDialog: true,
            builder: (_) => FilterSheet(
              applied: filter,
              onApply: (next) =>
                  ref.read(transactionFilterProvider.notifier).replace(next),
            ),
          ),
        )
        .then((_) {
          if (context.mounted) ref.invalidate(transactionListProvider);
        });
  }

  void _openSort(BuildContext context, WidgetRef ref, TransactionFilter filter) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => SortSheet(
          applied: filter.sort,
          onApply: (sort) => ref.read(transactionFilterProvider.notifier).setSort(sort),
        ),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.filter});

  final TransactionFilter filter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(transactionListProvider);
    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(transactionListProvider),
      color: context.palette.focusBorder,
      backgroundColor: context.palette.sheetElevated,
      child: ListView(
        padding: EdgeInsets.only(
          top: AppSpacing.lg,
          bottom: navBarClearance(context) + AppSizes.menuRowHeight + AppSpacing.sm,
        ),
        children: [
          _PeriodRow(filter: filter),
          const SizedBox(height: AppSpacing.lg),
          _Summary(filter: filter),
          const SizedBox(height: AppSpacing.lg),
          list.when(
            loading: () => const _ListSkeleton(),
            error: (error, stack) => Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxl),
              child: ErrorState(
                message: 'Transaksi tidak bisa dibaca dari penyimpanan.',
                onRetry: () => ref.invalidate(transactionListProvider),
              ),
            ),
            data: (rows) =>
                rows.isEmpty ? _Empty(filter: filter) : _GroupedList(rows: rows),
          ),
        ],
      ),
    );
  }
}

class _PeriodRow extends ConsumerWidget {
  const _PeriodRow({required this.filter});

  final TransactionFilter filter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final period = periodLabelFor(filter) ?? TransactionPeriod.semua;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.screenPadding),
      child: Row(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.brandBackground,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: PeriodChip(
              label: labelForPeriod(period),
              onTap: () => _pickPeriod(context, ref),
            ),
          ),
          const Spacer(),
          if (filter.hasActiveConstraints)
            _ClearChip(
              onPressed: () =>
                  ref.read(transactionFilterProvider.notifier).clearConstraints(),
            ),
        ],
      ),
    );
  }

  void _pickPeriod(BuildContext context, WidgetRef ref) {
    final current = periodLabelFor(filter) ?? TransactionPeriod.semua;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.palette.sheetElevated,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final period in TransactionPeriod.values)
              ListTile(
                minVerticalPadding: AppSpacing.md,
                title: Text(
                  labelForPeriod(period),
                  style: AppTextStyles.bodyLarge.copyWith(
                    color: period == current
                        ? context.palette.focusBorder
                        : context.palette.textPrimary,
                  ),
                ),
                trailing: period == current
                    ? Icon(Icons.check, color: context.palette.focusBorder)
                    : null,
                onTap: () {
                  ref.read(transactionFilterProvider.notifier).setPeriod(period);
                  Navigator.of(context).pop();
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _Summary extends ConsumerWidget {
  const _Summary({required this.filter});

  final TransactionFilter filter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(monthlySummaryProvider);
    final period = periodLabelFor(filter);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.screenPadding),
      child: summary.when(
        loading: () => const _SummarySkeleton(),
        error: (error, stack) =>
            _SummaryRetry(onPressed: () => ref.invalidate(monthlySummaryProvider)),
        data: (value) => MonthlySummaryCard(
          periodLabel: period == null
              ? filter.from == null
                    ? 'Semua'
                    : formatTanggalPanjang(filter.from!)
              : labelForPeriod(period),
          totalExpense: value.totalExpense,
          totalIncome: value.totalIncome,
        ),
      ),
    );
  }
}

class _GroupedList extends ConsumerWidget {
  const _GroupedList({required this.rows});

  final List<Transaction> rows;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final children = <Widget>[];
    for (final group in _groupByDay(rows)) {
      children.add(_GroupHeading(groupLabelForKey(group.key, now)));
      for (final row in group.rows) {
        children.add(
          _SwipeableRow(
            key: ValueKey(row.id),
            row: row,
            onDelete: () => _delete(context, ref, row),
          ),
        );
      }
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, Transaction row) async {
    final notifier = ref.read(transactionListProvider.notifier);
    final deleted = await notifier.softDelete(row);
    if (!context.mounted) return;
    if (deleted == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Transaksi gagal dihapus')));
      return;
    }
    UndoSnackbar.show(
      context,
      message: 'Transaksi dihapus',
      onUndo: () {
        notifier.restore(deleted);
      },
    );
  }
}

class _SwipeableRow extends StatelessWidget {
  const _SwipeableRow({required this.row, required this.onDelete, super.key});

  final Transaction row;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final isIncome = row.tipe.isIncome;
    final style = styleFor(
      row.kategoriColorValue ?? AppColors.categoryLainnya.toARGB32(),
      row.kategoriIconCode ?? styleLainnya.icon.codePoint,
    );
    return Slidable(
      key: ValueKey('slidable-${row.id}'),
      endActionPane: ActionPane(
        motion: const DrawerMotion(),
        extentRatio: 0.25,
        children: [
          SlidableAction(
            onPressed: (_) => onDelete(),
            backgroundColor: context.palette.expenseNegative,
            foregroundColor: context.palette.focusForeground,
            icon: Icons.delete_outline,
            label: 'Hapus',
            borderRadius: const BorderRadius.horizontal(
              right: Radius.circular(AppRadius.card),
            ),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.screenPadding),
        child: TransactionListItem(
          title: row.judul,
          amount: row.nominal,
          isIncome: isIncome,
          // A category labels an expense; a wallet labels income, which has no category. Saying
          // "Tanpa Kategori" under every income would be rendering a state the form refuses to
          // write.
          subtitle: isIncome ? (row.dompetNama ?? 'Tanpa dompet') : row.kategoriNama,
          icon: style.icon,
          accent: style.ink(context),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => TransactionDetailScreen(transactionId: row.id),
            ),
          ),
        ),
      ),
    );
  }
}

class _GroupHeading extends StatelessWidget {
  const _GroupHeading(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.screenPadding,
        AppSpacing.md,
        AppSizes.screenPadding,
        AppSpacing.xs,
      ),
      child: Text(
        label,
        style: AppTextStyles.bodySmall.copyWith(color: context.palette.textSecondary),
      ),
    );
  }
}

class _Empty extends ConsumerWidget {
  const _Empty({required this.filter});

  final TransactionFilter filter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kategoriId = filter.kategoriId;
    final copy = emptyListCopy(
      filter,
      kategoriNama: kategoriId == null
          ? null
          : ref.watch(categoryByIdProvider(kategoriId))?.nama,
    );
    return EmptyState(
      icon: filter.hasActiveConstraints ? Icons.search_off : Icons.receipt_long_outlined,
      title: copy.title,
      body: copy.body,
      actionLabel: filter.hasActiveConstraints ? 'Hapus filter' : 'Tambah transaksi',
      onAction: filter.hasActiveConstraints
          ? () => ref.read(transactionFilterProvider.notifier).clearConstraints()
          : () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const TransactionFormScreen()),
            ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton.extended(
      heroTag: 'riwayatAdd',
      onPressed: onPressed,
      backgroundColor: context.palette.focusBorder,
      foregroundColor: context.palette.focusForeground,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.pill)),
      icon: const Icon(Icons.add),
      label: const Text('Tambah'),
    );
  }
}

class _HeaderAction extends StatelessWidget {
  const _HeaderAction({required this.icon, required this.label, required this.onPressed});

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      icon: Icon(icon, color: AppColors.textOnBrandPrimary),
      tooltip: label,
    );
  }
}

class _ClearChip extends StatelessWidget {
  const _ClearChip({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: Container(
        constraints: const BoxConstraints(minHeight: 32),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(color: context.palette.inputBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Hapus filter',
              style: AppTextStyles.bodySmall.copyWith(color: context.palette.textPrimary),
            ),
            const SizedBox(width: AppSpacing.xs),
            Icon(Icons.close, size: 14, color: context.palette.textPrimary),
          ],
        ),
      ),
    );
  }
}

class _ListSkeleton extends StatelessWidget {
  const _ListSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < 5; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Container(
              height: AppSizes.listRowMinHeight,
              decoration: BoxDecoration(
                color: context.palette.hairline,
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
            ),
          ),
      ],
    );
  }
}

class _SummarySkeleton extends StatelessWidget {
  const _SummarySkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 160,
      decoration: BoxDecoration(
        color: context.palette.hairline,
        borderRadius: BorderRadius.circular(AppRadius.tile),
      ),
    );
  }
}

/// The summary card failing to load is not a whole-screen failure, and the list right below it
/// has its own error state. A full `ErrorState` here would stack two of them, so this stays a
/// single quiet line — but silent `SizedBox.shrink()` hid the failure entirely.
class _SummaryRetry extends StatelessWidget {
  const _SummaryRetry({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.palette.sheetElevated,
        borderRadius: BorderRadius.circular(AppRadius.tile),
        boxShadow: [context.palette.cardShadow],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.lg,
        ),
        child: Row(
          children: [
            Icon(Icons.error_outline, size: 18, color: context.palette.expenseNegative),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                'Ringkasan gagal dimuat',
                style: AppTextStyles.bodySmall.copyWith(
                  color: context.palette.textSecondary,
                ),
              ),
            ),
            TextButton(
              onPressed: onPressed,
              style: TextButton.styleFrom(
                foregroundColor: context.palette.focusBorder,
                visualDensity: VisualDensity.compact,
              ),
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}

class _DayGroup {
  const _DayGroup(this.key, this.rows);

  final String key;
  final List<Transaction> rows;
}

List<_DayGroup> _groupByDay(List<Transaction> rows) {
  final byKey = <String, List<Transaction>>{};
  for (final row in rows) {
    final key = groupKeyForDate(DateTime.fromMillisecondsSinceEpoch(row.tanggal));
    byKey.putIfAbsent(key, () => []).add(row);
  }
  return [for (final entry in byKey.entries) _DayGroup(entry.key, entry.value)];
}
