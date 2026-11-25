import 'package:caqu/core/utils/currency_format.dart';
import 'package:caqu/design/app_colors.dart';
import 'package:caqu/design/app_palette.dart';
import 'package:caqu/design/app_spacing.dart';
import 'package:caqu/design/app_text_styles.dart';
import 'package:caqu/features/auth/presentation/auth_providers.dart';
import 'package:caqu/features/report/presentation/laporan_screen.dart';
import 'package:caqu/features/report/presentation/report_providers.dart';
import 'package:caqu/features/transaction/domain/transaction.dart';
import 'package:caqu/features/transaction/domain/transaction_filter.dart';
import 'package:caqu/features/transaction/presentation/transaction_providers.dart';
import 'package:caqu/features/wallet/presentation/dompet_screen.dart';
import 'package:caqu/features/wallet/presentation/wallet_providers.dart';
import 'package:caqu/widgets/app_bottom_nav_bar.dart';
import 'package:caqu/widgets/category_tile.dart';
import 'package:caqu/widgets/error_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'transaction_form_screen.dart';

/// The two canvases are one `Expanded` each, so the brand and the sheet are always the same
/// height whichever screen size or text scale arrives. The top inset is padding rather than a
/// [SafeArea] so the brand gradient reaches the status bar, and [SystemUiOverlayStyle.dark] keeps
/// the status bar icons readable on it. Do not swap either one back.
///
/// The whole column reserves `navBarClearance` at the bottom, so both halves end at the top of the
/// floating pill: Home is the one screen that does not scroll under it. A centred 2x2 grid cannot
/// read as scrollable behind a bar, so the tiles stay clear instead. The strip below is `sheet`, so
/// the reserve is invisible.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  void _openForm(BuildContext context, TransactionType type) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => TransactionFormScreen(presetType: type)));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Padding(
        padding: EdgeInsets.only(bottom: navBarClearance(context)),
        child: Column(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  gradient: AppColors.brandCanvasGradient,
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(AppRadius.sheetTop),
                  ),
                ),
                child: Padding(
                  padding: EdgeInsets.only(
                    top: MediaQuery.paddingOf(context).top + AppSpacing.md,
                    bottom: AppSpacing.md,
                  ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: AppSizes.screenPadding),
                    child: _BrandSummary(filter: ref.watch(transactionFilterProvider)),
                  ),
                ),
              ),
            ),
            Expanded(
              child: Container(
                color: context.palette.sheet,
                // The grid is 302 dp tall by aspect ratio and this half is (screen minus the pill)
                // over two, so on a very short screen it still does not fit. minHeight is the
                // viewport, which centres the grid when there is room and scrolls when there is
                // not; the viewport ends at the pill, so the rows never slide under it.
                child: LayoutBuilder(
                  builder: (context, constraints) => SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: constraints.maxHeight),
                      child: Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: AppSizes.screenPadding,
                          ),
                          child: GridView.count(
                            crossAxisCount: 2,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            mainAxisSpacing: AppSpacing.md,
                            crossAxisSpacing: AppSpacing.md,
                            childAspectRatio: AppSizes.homeTileAspectRatio,
                            children: [
                              CategoryTile(
                                icon: Icons.arrow_upward,
                                accent: context.palette.expenseNegative,
                                label: 'Pengeluaran',
                                onTap: () => _openForm(context, TransactionType.expense),
                              ),
                              CategoryTile(
                                icon: Icons.arrow_downward,
                                accent: context.palette.incomePositive,
                                label: 'Pemasukan',
                                onTap: () => _openForm(context, TransactionType.income),
                              ),
                              CategoryTile(
                                icon: Icons.account_balance_wallet,
                                accent: context.palette.categoryTransport,
                                label: 'Dompet',
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(builder: (_) => const DompetScreen()),
                                ),
                              ),
                              CategoryTile(
                                icon: Icons.bar_chart,
                                accent: context.palette.categoryHiburan,
                                label: 'Laporan',
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => const LaporanScreen(),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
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

/// The summary on the brand header, in four vertical slots: the greeting flush to the top, the
/// period control under it, the balance in the middle, the period's two totals at the bottom
/// above the seam.
///
/// The balance is the all-time figure from [balanceProvider], so it holds still while the period
/// moves; only the two totals change. The totals read the shared filter rather than a period of
/// their own, so the figures here are the same ones Riwayat and Laporan describe. Because the
/// period is a control on this screen, moving it moves both totals at once instead of leaving Home
/// a dead end only changeable from another tab.
///
/// Two `Spacer`s put the middle slot at true centre only when the top and bottom blocks are equal
/// height. They are not (the greeting, the period control and a custom range's label against the
/// totals), so the balance's label sits a few dp above centre. A `Stack` with `Alignment.center`
/// would fix that and cost three lines; a few dp is not worth a second layout.
class _BrandSummary extends ConsumerStatefulWidget {
  const _BrandSummary({required this.filter});

  final TransactionFilter filter;

  @override
  ConsumerState<_BrandSummary> createState() => _BrandSummaryState();
}

class _BrandSummaryState extends ConsumerState<_BrandSummary> {
  bool _obscured = true;

  @override
  Widget build(BuildContext context) {
    final filter = widget.filter;
    final name = ref
        .watch(userNameProvider)
        .when(data: (value) => value, loading: () => '', error: (error, stack) => '');
    final balance = ref.watch(balanceProvider);
    final summary = ref.watch(monthlySummaryProvider);
    final failed = balance.hasError || summary.hasError;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Greeting(name: name),
        const SizedBox(height: AppSpacing.sm),
        _PeriodSegments(filter: filter),
        // The three named periods are already named on the segments, so a second line repeating
        // them is noise. A custom range from the date picker has no segment to light up, and a
        // control with nothing selected and no explanation reads as broken.
        if (periodLabelFor(filter) == null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            periodLabelText(filter),
            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textOnBrandPrimary),
          ),
        ],
        const Spacer(),
        // Not zeros. A zero that silently means "the read failed" is the one number a person
        // checking their spending cannot afford to be wrong about.
        if (failed)
          ErrorState(
            canvas: StateCanvas.brand,
            message: 'Saldo dan ringkasan gagal dimuat dari penyimpanan.',
            onRetry: () {
              ref.invalidate(balanceProvider);
              ref.invalidate(monthlySummaryProvider);
            },
          )
        else
          balance.when(
            loading: () => const _SummaryPlaceholder(),
            error: (error, stack) => const SizedBox.shrink(),
            data: (value) => _BalanceFigure(
              amount: value,
              obscured: _obscured,
              onToggle: () => setState(() => _obscured = !_obscured),
            ),
          ),
        const Spacer(),
        if (!failed)
          summary.maybeWhen(
            data: (value) => _TotalsPair(
              expense: value.totalExpense,
              income: value.totalIncome,
              obscured: _obscured,
            ),
            orElse: () => const SizedBox.shrink(),
          ),
      ],
    );
  }
}

/// One line, above the period control. It is subordinate to the balance on purpose — the greeting
/// is orientation, the balance is the answer — so it takes the secondary on-brand colour rather
/// than the primary one the figures use. An unset name still gets a welcome instead of a bare
/// "Halo,".
class _Greeting extends StatelessWidget {
  const _Greeting({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Text(
      name.isEmpty ? 'Selamat datang' : 'Halo, $name',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textOnBrandSecondary),
    );
  }
}

/// Three-way period control, segmented rather than a dropdown. It is a different widget from
/// [PeriodChip] because a chip is a trigger for one menu and this is the choice itself.
///
/// The selected segment is the only near-black thing on the brand half, which is what makes the
/// current period readable at a glance without a label above it.
class _PeriodSegments extends ConsumerWidget {
  const _PeriodSegments({required this.filter});

  final TransactionFilter filter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = periodLabelFor(filter);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.segmentTrackOnBrand,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: SizedBox(
          height: AppSizes.minTouchTarget,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xs),
            child: Row(
              children: [
                for (final period in TransactionPeriod.values)
                  Expanded(
                    child: _Segment(
                      label: labelForPeriod(period),
                      isSelected: selected == period,
                      onTap: () =>
                          ref.read(transactionFilterProvider.notifier).setPeriod(period),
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

class _Segment extends StatelessWidget {
  const _Segment({required this.label, required this.isSelected, required this.onTap});

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: isSelected ? AppColors.textOnBrandPrimary : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            onTap: onTap,
            child: Center(
              // Not overflow safety. flutter_test draws every glyph a full em wide, which puts
              // "Bulan Lalu" at 140 dp inside a 118 dp segment; Sora on the device fits at full size
              // and this never scales there.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                  child: Text(
                    label,
                    maxLines: 1,
                    style: AppTextStyles.titleMedium.copyWith(
                      color: isSelected
                          ? AppColors.brandGradientTop
                          : AppColors.textOnBrandPrimary,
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

/// The middle slot: everything left over across all time, not per period. The only 44 dp figure in
/// the app, and the one number the brand half exists to answer. A negative balance renders as
/// negative rather than clamped, the same rule the Dompet screen states for the same figure.
///
/// It starts obscured, like a banking app: the balance is the one figure on the screen someone
/// can read over a shoulder, so it takes a deliberate tap to reveal. The masked form keeps the
/// `amountHero` size so the slot does not resize, and takes the neutral on-brand colour because a
/// red or green mask would leak the sign it is hiding.
class _BalanceFigure extends StatelessWidget {
  const _BalanceFigure({
    required this.amount,
    required this.obscured,
    required this.onToggle,
  });

  final int amount;
  final bool obscured;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _Figure(
            label: 'Sisa Uang',
            amount: obscured
                ? 'Rp \u2022\u2022\u2022\u2022\u2022\u2022'
                : formatRupiahBalance(amount),
            color: obscured
                ? AppColors.textOnBrandPrimary
                : amount < 0
                ? AppColors.expenseOnBrand
                : AppColors.incomeOnBrand,
            style: AppTextStyles.amountHero,
          ),
        ),
        IconButton(
          onPressed: onToggle,
          tooltip: obscured ? 'Tampilkan sisa uang' : 'Sembunyikan sisa uang',
          padding: EdgeInsets.zero,
          color: AppColors.textOnBrandPrimary,
          constraints: const BoxConstraints.tightFor(
            width: AppSizes.minTouchTarget,
            height: AppSizes.minTouchTarget,
          ),
          icon: Icon(
            obscured ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          ),
        ),
      ],
    );
  }
}

/// The bottom slot: the two directions the net came from, under the divider. Colour is not what
/// tells them apart — they sit at 1.03:1 against each other by design, so the labels carry it,
/// the same rule `currency_format.dart` states for a row's sign.
///
/// Both figures obey the same [obscured] flag as the balance above them. The colour stays: the
/// labels already state each direction, so a mask does not hide anything the row is not saying.
class _TotalsPair extends StatelessWidget {
  const _TotalsPair({
    required this.expense,
    required this.income,
    required this.obscured,
  });

  final int expense;
  final int income;
  final bool obscured;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 1),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: _Figure(
                label: 'Pengeluaran',
                amount: obscured
                    ? 'Rp \u2022\u2022\u2022\u2022\u2022\u2022'
                    : formatRupiah(expense),
                color: AppColors.expenseOnBrand,
                style: AppTextStyles.amountSubtitle,
              ),
            ),
            Expanded(
              child: _Figure(
                label: 'Pemasukan',
                amount: obscured
                    ? 'Rp \u2022\u2022\u2022\u2022\u2022\u2022'
                    : formatRupiah(income),
                color: AppColors.incomeOnBrand,
                style: AppTextStyles.amountSubtitle,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// One labelled figure. The amount arrives as a string so the hero can carry a sign and the pair
/// cannot; the previous version made that a flag and left a bare-figure branch nobody used.
class _Figure extends StatelessWidget {
  const _Figure({
    required this.label,
    required this.amount,
    required this.color,
    required this.style,
  });

  final String label;
  final String amount;
  final Color color;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textOnBrandPrimary),
        ),
        const SizedBox(height: AppSpacing.xs),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(amount, style: style.copyWith(color: color)),
        ),
      ],
    );
  }
}

/// Mirrors the two real slots: the balance in the middle, the pair below the divider. Sized to the
/// blocks they replace so the brand half does not jump when the figures arrive.
class _SummaryPlaceholder extends StatelessWidget {
  const _SummaryPlaceholder();

  static const _bar = Color(0x1F000000);

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: SizedBox(height: 24, child: ColoredBox(color: _bar)),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: SizedBox(height: 24, child: ColoredBox(color: _bar)),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        const Divider(height: 1),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: SizedBox(height: 24, child: ColoredBox(color: _bar)),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: SizedBox(height: 24, child: ColoredBox(color: _bar)),
            ),
          ],
        ),
      ],
    );
  }
}
