import 'package:caqu/core/utils/currency_format.dart';
import 'package:caqu/core/utils/date_format.dart';
import 'package:caqu/design/app_colors.dart';
import 'package:caqu/design/app_spacing.dart';
import 'package:caqu/design/app_text_styles.dart';
import 'package:caqu/design/category_style.dart';
import 'package:caqu/features/report/domain/category_breakdown.dart';
import 'package:caqu/features/report/presentation/report_providers.dart';
import 'package:caqu/features/transaction/domain/transaction_filter.dart';
import 'package:caqu/features/transaction/presentation/transaction_providers.dart';
import 'package:caqu/widgets/empty_state.dart';
import 'package:caqu/widgets/error_state.dart';
import 'package:caqu/widgets/sheet_screen.dart';
import 'package:caqu/widgets/sub_route_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Where the money went, by category. A pushed route, not a fourth tab — see `DESIGN.md` §5.7.
class LaporanScreen extends ConsumerWidget {
  const LaporanScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(transactionFilterProvider);
    final rows = ref.watch(categoryBreakdownProvider);
    return SubRouteScaffold(
      child: SheetScreen(
        title: 'Laporan',
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSizes.screenPadding,
            AppSpacing.lg,
            AppSizes.screenPadding,
            AppSpacing.xxl,
          ),
          children: [
            Text(
              _periodLabel(filter),
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textOnDarkSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            rows.when(
              loading: () => const _BreakdownSkeleton(),
              error: (error, stack) => Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxl),
                child: ErrorState(
                  message: 'Laporan tidak bisa dihitung dari penyimpanan.',
                  onRetry: () => ref.invalidate(categoryBreakdownProvider),
                ),
              ),
              data: (breakdown) => _Body(breakdown: breakdown, filter: filter),
            ),
          ],
        ),
      ),
    );
  }
}

String _periodLabel(TransactionFilter filter) {
  final period = periodLabelFor(filter);
  if (period != null) return labelForPeriod(period);
  if (filter.from == null) return 'Semua';
  return formatTanggalPanjang(filter.from!);
}

/// "on this period" is the only thing the user cannot read off the label already above, so the
/// empty sentence names it rather than restating what the report does. A custom date range has no
/// friendly name to offer, so that case keeps the generic wording.
String _emptyBody(TransactionFilter filter) {
  final period = periodLabelFor(filter);
  if (period == null) {
    return 'Laporan menampilkan pengeluaran per kategori untuk periode yang dipilih.';
  }
  return 'Tidak ada pengeluaran yang bisa dirinci ${labelForPeriod(period).toLowerCase()}.';
}

class _Body extends StatelessWidget {
  const _Body({required this.breakdown, required this.filter});

  final List<CategoryBreakdown> breakdown;
  final TransactionFilter filter;

  @override
  Widget build(BuildContext context) {
    if (breakdown.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
        child: EmptyState(
          icon: Icons.donut_large_outlined,
          title: 'Belum ada pengeluaran',
          body: _emptyBody(filter),
        ),
      );
    }
    final total = breakdown.fold<int>(0, (sum, row) => sum + row.total);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Total Pengeluaran',
          style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textOnDarkSecondary),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          formatRupiah(total),
          style: AppTextStyles.amountLarge.copyWith(color: AppColors.neutralAmount),
        ),
        const SizedBox(height: AppSpacing.xl),
        for (final row in breakdown) _BreakdownRow(row: row, total: total),
      ],
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow({required this.row, required this.total});

  final CategoryBreakdown row;
  final int total;

  @override
  Widget build(BuildContext context) {
    final style = styleFor(row.colorValue, row.iconCode);
    final share = row.shareOf(total);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: AppSizes.categoryIconTile,
                height: AppSizes.categoryIconTile,
                decoration: BoxDecoration(
                  color: style.tiledBackground,
                  borderRadius: BorderRadius.circular(AppRadius.card / 2),
                ),
                child: Icon(style.icon, color: style.color, size: 20),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  row.nama,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyLarge.copyWith(
                    color: AppColors.textOnDarkPrimary,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                formatRupiah(row.total),
                style: AppTextStyles.amountMedium.copyWith(
                  color: AppColors.neutralAmount,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              SizedBox(
                width: 48,
                child: Text(
                  formatPercent(share),
                  textAlign: TextAlign.right,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textOnDarkSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          _Bar(share: share, color: style.color),
        ],
      ),
    );
  }
}

/// The bar is layout, not plotting — a `FractionallySizedBox` whose width factor is the share.
/// See `AGENTS.md` §9: no charting package in v1.
///
/// The floor keeps a real category visible. At 0.4% the bar is a quarter of a pixel, which reads
/// as "this category is not in the report" — the opposite of what the number above it says.
class _Bar extends StatelessWidget {
  const _Bar({required this.share, required this.color});

  final double share;
  final Color color;

  static const minVisibleFraction = 0.015;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 8,
      child: LayoutBuilder(
        builder: (context, constraints) => Stack(
          children: [
            Container(
              decoration: BoxDecoration(
                color: AppColors.hairline,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: share.clamp(minVisibleFraction, 1.0),
                child: Container(
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String formatPercent(double share) {
  final percent = share * 100;
  return percent >= 10
      ? '${percent.toStringAsFixed(0)}%'
      : '${percent.toStringAsFixed(1)}%';
}

class _BreakdownSkeleton extends StatelessWidget {
  const _BreakdownSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 140,
          height: 12,
          decoration: BoxDecoration(
            color: AppColors.darkSheetElevated,
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          width: 180,
          height: 24,
          decoration: BoxDecoration(
            color: AppColors.darkSheetElevated,
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        for (var i = 0; i < 4; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.darkSheetElevated,
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
            ),
          ),
      ],
    );
  }
}
