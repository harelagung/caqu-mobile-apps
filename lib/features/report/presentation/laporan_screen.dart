import 'package:caqu/core/utils/currency_format.dart';
import 'package:caqu/core/utils/date_format.dart';
import 'package:caqu/design/app_colors.dart';
import 'package:caqu/design/app_palette.dart';
import 'package:caqu/design/app_spacing.dart';
import 'package:caqu/design/app_text_styles.dart';
import 'package:caqu/features/priority/presentation/priority_screen.dart';
import 'package:caqu/features/report/domain/category_breakdown.dart';
import 'package:caqu/features/report/domain/wallet_breakdown.dart';
import 'package:caqu/features/report/presentation/breakdown_style.dart';
import 'package:caqu/features/report/presentation/report_donut_chart.dart';
import 'package:caqu/features/report/presentation/report_providers.dart';
import 'package:caqu/features/transaction/domain/transaction_filter.dart';
import 'package:caqu/features/transaction/presentation/transaction_providers.dart';
import 'package:caqu/features/wallet/presentation/wallet_providers.dart';
import 'package:caqu/widgets/app_bottom_nav_bar.dart';
import 'package:caqu/widgets/empty_state.dart';
import 'package:caqu/widgets/error_state.dart';
import 'package:caqu/widgets/sheet_back_button.dart';
import 'package:caqu/widgets/sheet_screen.dart';
import 'package:caqu/widgets/sub_route_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Where the money went, by category, or where it came from, by wallet. A pushed route, not a
/// fourth tab. See `DESIGN.md` §5.7.
///
/// The direction is screen-local state, not a provider: it is which half of the same report the
/// user is looking at, and it deliberately resets to Pengeluaran on every visit.
class LaporanScreen extends ConsumerStatefulWidget {
  const LaporanScreen({super.key});

  @override
  ConsumerState<LaporanScreen> createState() => _LaporanScreenState();
}

class _LaporanScreenState extends ConsumerState<LaporanScreen> {
  _ReportDirection _direction = _ReportDirection.pengeluaran;

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(transactionFilterProvider);
    return SubRouteScaffold(
      child: SheetScreen(
        title: 'Laporan',
        leading: const SheetBackButton(),
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSizes.screenPadding,
                  AppSpacing.lg,
                  AppSizes.screenPadding,
                  AppSpacing.lg,
                ),
                children: [
                  _DirectionControl(
                    direction: _direction,
                    onChanged: (next) => setState(() => _direction = next),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _RangeRow(filter: filter),
                  const SizedBox(height: AppSpacing.md),
                  const _PriorityLink(),
                  const SizedBox(height: AppSpacing.xl),
                  if (_direction == _ReportDirection.pengeluaran)
                    _ExpenseSection(filter: filter)
                  else
                    _IncomeSection(filter: filter),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.only(bottom: navBarClearance(context) + AppSpacing.sm),
              child: _PeriodSegments(filter: filter),
            ),
          ],
        ),
      ),
    );
  }
}

enum _ReportDirection {
  pengeluaran('Pengeluaran'),
  pemasukan('Pemasukan');

  const _ReportDirection(this.label);

  final String label;
}

/// The report's lens. A segmented control like the period below it, so the screen speaks one
/// control vocabulary. The order is what then when: the direction changes what the report is
/// about, the period changes which slice of it.
class _DirectionControl extends StatelessWidget {
  const _DirectionControl({required this.direction, required this.onChanged});

  final _ReportDirection direction;
  final ValueChanged<_ReportDirection> onChanged;

  @override
  Widget build(BuildContext context) {
    return _SegmentedBox(
      children: [
        for (final option in _ReportDirection.values)
          _Segment(
            label: option.label,
            selected: direction == option,
            onTap: () => onChanged(option),
          ),
      ],
    );
  }
}

class _ExpenseSection extends ConsumerWidget {
  const _ExpenseSection({required this.filter});

  final TransactionFilter filter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rows = ref.watch(categoryBreakdownProvider);
    return rows.when(
      loading: () => const _BreakdownSkeleton(),
      error: (error, stack) =>
          _ReportError(onRetry: () => ref.invalidate(categoryBreakdownProvider)),
      data: (breakdown) {
        if (breakdown.isEmpty) {
          return _EmptyReport(
            icon: Icons.donut_large_outlined,
            title: 'Belum ada pengeluaran',
            body: _emptyBody(filter),
          );
        }
        final total = breakdown.fold<int>(0, (sum, row) => sum + row.total);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _HeroSummary(
              caption: 'Total pengeluaran',
              total: total,
              countLabel: '${breakdown.length} kategori',
              semanticLabel: 'Pengeluaran per kategori',
              slices: [
                for (final row in breakdown)
                  DonutSlice(color: breakdownStyle(row).ink(context), value: row.total),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            for (final row in breakdown) _expenseRow(context, row, total),
          ],
        );
      },
    );
  }

  Widget _expenseRow(BuildContext context, CategoryBreakdown row, int total) {
    final style = breakdownStyle(row);
    return _ShareRow(
      icon: style.icon,
      iconBackground: style.tiledBackground(context),
      iconColor: style.ink(context),
      barColor: style.ink(context),
      label: row.nama,
      amount: row.total,
      share: row.shareOf(total),
    );
  }
}

class _IncomeSection extends ConsumerWidget {
  const _IncomeSection({required this.filter});

  final TransactionFilter filter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rows = ref.watch(incomeByWalletProvider);
    return rows.when(
      loading: () => const _BreakdownSkeleton(),
      error: (error, stack) =>
          _ReportError(onRetry: () => ref.invalidate(incomeByWalletProvider)),
      data: (income) {
        if (income.isEmpty) {
          return _EmptyReport(
            icon: Icons.account_balance_wallet_outlined,
            title: 'Belum ada pemasukan',
            body: _emptyIncomeBody(filter),
          );
        }
        final total = income.fold<int>(0, (sum, row) => sum + row.total);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _HeroSummary(
              caption: 'Total pemasukan',
              total: total,
              countLabel: '${income.length} dompet',
              semanticLabel: 'Pemasukan per dompet',
              slices: [
                for (final (rank, row) in income.indexed)
                  DonutSlice(
                    color: _incomeRampColor(context, rank, income.length),
                    value: row.total,
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            for (final (rank, row) in income.indexed)
              _incomeRow(context, row, rank, income.length, total),
          ],
        );
      },
    );
  }

  Widget _incomeRow(
    BuildContext context,
    WalletBreakdown row,
    int rank,
    int count,
    int total,
  ) {
    final palette = context.palette;
    return _ShareRow(
      icon: Icons.account_balance_wallet_outlined,
      iconBackground: Color.alphaBlend(
        palette.focusBorder.withValues(alpha: 0.12),
        palette.sheetElevated,
      ),
      iconColor: palette.focusBorder,
      barColor: _incomeRampColor(context, rank, count),
      label: row.nama,
      amount: row.total,
      share: row.shareOf(total),
    );
  }
}

/// The wallet has no stored colour, so the income ring and bars use one hue stepped by rank: the
/// largest wallet is full brand and each smaller one steps toward deep teal. Sequential, not
/// categorical, which is honest for an ordered list and keeps the report on one accent. The ramp
/// darkens rather than lightens because a step toward the sheet would fall below 3:1. In the
/// dark the direction mirrors: bright teal stepping toward light grey, since deep teal on a dark
/// sheet fails for the same reason.
Color _incomeRampColor(BuildContext context, int rank, int count) {
  final palette = context.palette;
  final dark = Theme.of(context).brightness == Brightness.dark;
  if (count <= 1) return palette.focusBorder;
  final t = rank / (count - 1) * 0.62;
  return Color.lerp(
    palette.focusBorder,
    dark ? palette.textSecondary : AppColors.textOnBrandSecondary,
    t,
  )!;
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

String _emptyIncomeBody(TransactionFilter filter) {
  final period = periodLabelFor(filter);
  if (period == null) {
    return 'Laporan menampilkan pemasukan per dompet untuk periode yang dipilih.';
  }
  return 'Tidak ada pemasukan yang bisa dirinci ${labelForPeriod(period).toLowerCase()}.';
}

/// The custom range trigger, on its own line under the direction control. The period itself is
/// pinned at the bottom of the screen; this row stays here because a custom range is a different
/// kind of choice from the three named periods, and its label describes the range.
class _RangeRow extends ConsumerWidget {
  const _RangeRow({required this.filter});

  final TransactionFilter filter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final period = periodLabelFor(filter);
    return Row(
      children: [
        if (period == null) ...[
          Icon(Icons.event, size: 16, color: context.palette.textSecondary),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              _rangeLabel(filter),
              style: AppTextStyles.bodyMedium.copyWith(
                color: context.palette.textSecondary,
              ),
            ),
          ),
        ] else
          const Spacer(),
        _CustomRangeButton(
          label: period == null ? 'Ubah tanggal' : 'Pilih tanggal',
          onTap: () => _pickRange(context, ref),
        ),
      ],
    );
  }

  Future<void> _pickRange(BuildContext context, WidgetRef ref) async {
    final today = dayStart(DateTime.now());
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(today.year - 5),
      lastDate: today,
      initialDateRange: _initialRange(filter, today),
      helpText: 'Pilih rentang laporan',
      saveText: 'Terapkan',
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          datePickerTheme: DatePickerThemeData(
            backgroundColor: context.palette.sheetElevated,
            headerBackgroundColor: context.palette.sheet,
            headerForegroundColor: context.palette.textPrimary,
            dividerColor: context.palette.hairline,
            rangeSelectionBackgroundColor: AppColors.brandBackground,
          ),
        ),
        child: child!,
      ),
    );
    if (picked == null) return;
    // Read the applied filter after the await: the picker can outlive a write from another screen,
    // and replacing merges onto a stale copy would drop it.
    final applied = ref.read(transactionFilterProvider);
    ref
        .read(transactionFilterProvider.notifier)
        .replace(
          applied.copyWith(from: dayStart(picked.start), to: dayEndExclusive(picked.end)),
        );
  }
}

/// The report's own period control, pinned above the nav bar so the period stays reachable while
/// the report scrolls. It writes the one shared filter the rest of the app reads, so a range
/// chosen here is the range Home and Riwayat describe too.
///
/// A segmented control rather than a row of pills, the same control Home already shows; the
/// custom range is a different kind of choice, not a fourth segment.
class _PeriodSegments extends ConsumerWidget {
  const _PeriodSegments({required this.filter});

  final TransactionFilter filter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final period = periodLabelFor(filter);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.palette.sheet,
        border: Border(top: BorderSide(color: context.palette.hairline)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSizes.screenPadding,
          AppSpacing.sm,
          AppSizes.screenPadding,
          AppSpacing.sm,
        ),
        child: _SegmentedBox(
          children: [
            for (final option in TransactionPeriod.values)
              _Segment(
                label: labelForPeriod(option),
                selected: period == option,
                onTap: () =>
                    ref.read(transactionFilterProvider.notifier).setPeriod(option),
              ),
          ],
        ),
      ),
    );
  }
}

/// A custom range is stored half-open, so the picker is seeded with the exclusive end pulled back
/// one day and clamped to today: the current month ends in the future, and `showDateRangePicker`
/// rejects an initial range past `lastDate`.
DateTimeRange? _initialRange(TransactionFilter filter, DateTime today) {
  final from = filter.from;
  if (from == null) return null;
  final start = dayStart(from);
  final storedEnd = filter.to?.subtract(const Duration(days: 1)) ?? start;
  final end = storedEnd.isAfter(today) ? today : storedEnd;
  if (start.isAfter(end)) return DateTimeRange(start: today, end: today);
  return DateTimeRange(start: start, end: end);
}

String _rangeLabel(TransactionFilter filter) {
  final from = filter.from;
  if (from == null) return 'Semua tanggal';
  final lastDay = filter.to?.subtract(const Duration(days: 1)) ?? from;
  return '${formatTanggalPendek(from)} - ${formatTanggalPendek(lastDay)}';
}

/// The tinted, clipped pill both segmented controls share, so the direction and the period read
/// as the same kind of control.
class _SegmentedBox extends StatelessWidget {
  const _SegmentedBox({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.palette.segmentTrack,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: SizedBox(
          height: AppSizes.minTouchTarget,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xs),
            child: Row(children: [for (final child in children) Expanded(child: child)]),
          ),
        ),
      ),
    );
  }
}

/// One segment of a segmented control. The selected segment is the only brand fill in its box, so
/// the state reads without a label above it. The label is `titleMedium` like Home's segments, and
/// `FittedBox` is what keeps a long word such as "Pengeluaran" or "Bulan Lalu" on one line at full
/// size rather than ellipsizing it.
class _Segment extends StatelessWidget {
  const _Segment({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: selected ? context.palette.focusBorder : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            onTap: onTap,
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                  child: Text(
                    label,
                    maxLines: 1,
                    style: AppTextStyles.titleMedium.copyWith(
                      color: selected
                          ? context.palette.focusForeground
                          : context.palette.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The one way into a period the three segments cannot express. A text trigger rather than a
/// fourth pill, because it is an affordance for a different control, not a fourth state of this
/// one.
class _CustomRangeButton extends StatelessWidget {
  const _CustomRangeButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.calendar_month_outlined,
                size: 18,
                color: context.palette.focusBorder,
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                label,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: context.palette.focusBorder,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PriorityLink extends StatelessWidget {
  const _PriorityLink();

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Material(
      color: palette.sheetElevated,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.card),
        onTap: () =>
            Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: (_) => const PriorityScreen())),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Container(
                width: AppSizes.categoryIconTile,
                height: AppSizes.categoryIconTile,
                decoration: BoxDecoration(
                  color: Color.alphaBlend(
                    palette.focusBorder.withValues(alpha: 0.12),
                    palette.sheetElevated,
                  ),
                  borderRadius: BorderRadius.circular(AppRadius.card / 2),
                ),
                child: Icon(Icons.savings_outlined, color: palette.focusBorder, size: 20),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Prioritas Hemat',
                      style: AppTextStyles.titleMedium.copyWith(
                        color: palette.textPrimary,
                      ),
                    ),
                    Text(
                      'Lihat kategori yang perlu dihemat',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: palette.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyReport extends StatelessWidget {
  const _EmptyReport({required this.icon, required this.title, required this.body});

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
      child: EmptyState(icon: icon, title: title, body: body),
    );
  }
}

class _ReportError extends StatelessWidget {
  const _ReportError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxl),
      child: ErrorState(
        message: 'Laporan tidak bisa dihitung dari penyimpanan.',
        onRetry: onRetry,
      ),
    );
  }
}

/// The screen's focal point: the period total, with the ring beside it as its visual explanation.
/// The number leads and the chart follows, which is the opposite of the dashboard default of a
/// centred ring holding the figure in its hole. Two elements, two jobs: the total answers "how
/// much", the ring answers "split how", and neither repeats a chart below.
class _HeroSummary extends StatelessWidget {
  const _HeroSummary({
    required this.caption,
    required this.total,
    required this.countLabel,
    required this.semanticLabel,
    required this.slices,
  });

  final String caption;
  final int total;
  final String countLabel;
  final String semanticLabel;
  final List<DonutSlice> slices;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                caption,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: context.palette.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  formatRupiah(total),
                  style: AppTextStyles.amountSubtitle.copyWith(
                    color: context.palette.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                countLabel,
                style: AppTextStyles.bodySmall.copyWith(
                  color: context.palette.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.lg),
        SizedBox(
          width: 132,
          height: 132,
          child: ReportDonutChart(slices: slices, semanticLabel: semanticLabel),
        ),
      ],
    );
  }
}

/// One ranked row, shared by both directions. Only the icon, its tile colour and the bar colour
/// differ; the shape, typography, and the share bar are the same, which is why this is one widget
/// and not two.
class _ShareRow extends StatelessWidget {
  const _ShareRow({
    required this.icon,
    required this.iconBackground,
    required this.iconColor,
    required this.barColor,
    required this.label,
    required this.amount,
    required this.share,
  });

  final IconData icon;
  final Color iconBackground;
  final Color iconColor;
  final Color barColor;
  final String label;
  final int amount;
  final double share;

  @override
  Widget build(BuildContext context) {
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
                  color: iconBackground,
                  borderRadius: BorderRadius.circular(AppRadius.card / 2),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyLarge.copyWith(
                    color: context.palette.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                formatRupiah(amount),
                style: AppTextStyles.amountMedium.copyWith(
                  color: context.palette.textPrimary,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              SizedBox(
                width: 48,
                child: Text(
                  formatPercent(share),
                  textAlign: TextAlign.right,
                  style: AppTextStyles.caption.copyWith(
                    color: context.palette.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          _Bar(share: share, color: barColor),
        ],
      ),
    );
  }
}

/// The bar is layout, not plotting: a `FractionallySizedBox` whose width factor is the share. It
/// is the report's one bar chart, because the ranked rows are what replace a separate chart. The
/// track is 10 dp rather than a hairline so it reads as a chart and not as a divider. See
/// `AGENTS.md` §9: no plotting package.
///
/// The floor keeps a real row visible. At 0.4% the bar is a quarter of a pixel, which reads as
/// "this entry is not in the report", the opposite of what the number above it says.
class _Bar extends StatelessWidget {
  const _Bar({required this.share, required this.color});

  final double share;
  final Color color;

  static const minVisibleFraction = 0.015;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 10,
      child: LayoutBuilder(
        builder: (context, constraints) => Stack(
          children: [
            Container(
              decoration: BoxDecoration(
                color: context.palette.hairline,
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

/// Traces the real layout: a caption, a figure, a count and the ring on the hero line, then row
/// placeholders. A skeleton that does not match where the content lands makes the screen jump when
/// the data arrives.
class _BreakdownSkeleton extends StatelessWidget {
  const _BreakdownSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SkeletonBar(width: 132, height: 12),
                  const SizedBox(height: AppSpacing.sm),
                  _SkeletonBar(width: 168, height: 26),
                  const SizedBox(height: AppSpacing.sm),
                  _SkeletonBar(width: 84, height: 12),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.lg),
            Container(
              width: 132,
              height: 132,
              decoration: BoxDecoration(
                color: context.palette.hairline,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        for (var i = 0; i < 4; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Container(
              height: 48,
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

class _SkeletonBar extends StatelessWidget {
  const _SkeletonBar({required this.width, required this.height});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: context.palette.hairline,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
    );
  }
}
