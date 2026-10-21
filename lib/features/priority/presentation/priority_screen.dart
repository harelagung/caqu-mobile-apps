import 'package:caqu/core/utils/currency_format.dart';
import 'package:caqu/core/utils/date_format.dart';
import 'package:caqu/core/utils/necessity_format.dart';
import 'package:caqu/design/app_palette.dart';
import 'package:caqu/design/app_spacing.dart';
import 'package:caqu/design/app_text_styles.dart';
import 'package:caqu/design/category_style.dart';
import 'package:caqu/features/priority/domain/priority_data.dart';
import 'package:caqu/features/priority/domain/saw_criterion.dart';
import 'package:caqu/features/priority/domain/saw_result.dart';
import 'package:caqu/features/priority/presentation/priority_providers.dart';
import 'package:caqu/widgets/empty_state.dart';
import 'package:caqu/widgets/error_state.dart';
import 'package:caqu/widgets/loading_state.dart';
import 'package:caqu/widgets/sheet_back_button.dart';
import 'package:caqu/widgets/sheet_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

final _scoreFormat = NumberFormat('0.0000', 'id_ID');
final _weightFormat = NumberFormat('0.00', 'id_ID');
final _shareFormat = NumberFormat('0.00%', 'id_ID');

class PriorityScreen extends ConsumerWidget {
  const PriorityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(priorityMonthProvider);
    final data = ref.watch(priorityDataProvider);

    return SheetScreen(
      title: 'Prioritas Hemat',
      leading: const SheetBackButton(),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSizes.screenPadding,
              AppSpacing.md,
              AppSizes.screenPadding,
              0,
            ),
            child: _MonthSelector(month: month),
          ),
          Expanded(
            child: data.when(
              loading: () => const LoadingState(label: 'Menyusun urutan...'),
              error: (error, stack) => ErrorState(
                message: 'Urutan belum bisa dihitung.',
                onRetry: () => ref.invalidate(priorityDataProvider),
              ),
              data: (value) => ListView(
                padding: EdgeInsets.fromLTRB(
                  AppSizes.screenPadding,
                  AppSpacing.lg,
                  AppSizes.screenPadding,
                  MediaQuery.paddingOf(context).bottom + AppSpacing.sm,
                ),
                children: [
                  _SummaryCard(data: value),
                  const SizedBox(height: AppSpacing.xl),
                  if (value.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
                      child: EmptyState(
                        icon: Icons.savings_outlined,
                        title: 'Belum ada pengeluaran',
                        body:
                            'Tidak ada pengeluaran pada ${formatBulanTahun(value.month)}. '
                            'Pilih bulan lain atau catat pengeluaran dulu.',
                      ),
                    )
                  else ...[
                    Text(
                      'Urutan prioritas',
                      style: AppTextStyles.titleLarge.copyWith(
                        color: context.palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Paling atas berarti paling perlu diperhatikan.',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: context.palette.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    for (final result in value.results) _RankingRow(result: result),
                    const SizedBox(height: AppSpacing.xl),
                    _MethodCard(results: value.results),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthSelector extends ConsumerWidget {
  const _MonthSelector({required this.month});

  final DateTime month;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canGoNext = month.isBefore(monthStart(DateTime.now()));
    return Row(
      children: [
        _MonthArrow(
          icon: Icons.chevron_left,
          label: 'Bulan sebelumnya',
          onTap: () => ref.read(priorityMonthProvider.notifier).previous(),
        ),
        Expanded(
          child: Text(
            formatBulanTahun(month),
            textAlign: TextAlign.center,
            style: AppTextStyles.titleLarge.copyWith(color: context.palette.textPrimary),
          ),
        ),
        _MonthArrow(
          icon: Icons.chevron_right,
          label: 'Bulan berikutnya',
          onTap: canGoNext ? () => ref.read(priorityMonthProvider.notifier).next() : null,
        ),
      ],
    );
  }
}

class _MonthArrow extends StatelessWidget {
  const _MonthArrow({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      child: IconButton(
        onPressed: onTap,
        icon: Icon(icon),
        color: context.palette.textPrimary,
        disabledColor: context.palette.textSecondary.withValues(alpha: 0.4),
        tooltip: label,
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.data});

  final PriorityData data;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: palette.sheetElevated,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Total pengeluaran bulan ini',
            style: AppTextStyles.bodyMedium.copyWith(color: palette.textSecondary),
          ),
          const SizedBox(height: AppSpacing.xs),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              formatRupiah(data.totalExpense),
              style: AppTextStyles.amountSubtitle.copyWith(color: palette.textPrimary),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${data.results.length} kategori diurutkan',
            style: AppTextStyles.bodySmall.copyWith(color: palette.textSecondary),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            data.hasPreviousMonthData
                ? 'Bulan lalu: ${formatRupiah(data.previousTotalExpense)}'
                : 'Belum ada data bulan lalu. Kenaikan belum bisa dibandingkan.',
            style: AppTextStyles.bodySmall.copyWith(color: palette.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _RankingRow extends StatelessWidget {
  const _RankingRow({required this.result});

  final SawResult result;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final alternative = result.alternative;
    final style = alternative.colorValue == 0
        ? uncategorisedStyle
        : styleFor(alternative.colorValue, alternative.iconCode);

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: palette.sheetElevated,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: result.rank == 1 ? palette.focusBorder : palette.segmentTrack,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '${result.rank}',
                style: AppTextStyles.caption.copyWith(
                  color: result.rank == 1
                      ? palette.focusForeground
                      : palette.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Container(
            width: AppSizes.categoryIconTile,
            height: AppSizes.categoryIconTile,
            decoration: BoxDecoration(
              color: style.tiledBackground(context),
              borderRadius: BorderRadius.circular(AppRadius.card / 2),
            ),
            child: Icon(style.icon, color: style.ink(context), size: 20),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  alternative.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyLarge.copyWith(color: palette.textPrimary),
                ),
                Text(
                  '${formatRupiah(alternative.expense)} • ${alternative.frequency} transaksi',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall.copyWith(color: palette.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MethodCard extends StatefulWidget {
  const _MethodCard({required this.results});

  final List<SawResult> results;

  @override
  State<_MethodCard> createState() => _MethodCardState();
}

class _MethodCardState extends State<_MethodCard> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Material(
      color: palette.sheetElevated,
      borderRadius: BorderRadius.circular(AppRadius.card),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Semantics(
            button: true,
            expanded: _open,
            child: InkWell(
              onTap: () => setState(() => _open = !_open),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Cara menghitung',
                            style: AppTextStyles.titleMedium.copyWith(
                              color: palette.textPrimary,
                            ),
                          ),
                          Text(
                            'Lihat faktor dan angka di balik urutan ini.',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: palette.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    AnimatedRotation(
                      turns: _open ? 0.5 : 0,
                      duration: const Duration(milliseconds: 180),
                      child: Icon(Icons.expand_more, color: palette.textSecondary),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            alignment: Alignment.topCenter,
            child: _open
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      0,
                      AppSpacing.md,
                      AppSpacing.md,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Divider(height: 1, color: palette.hairline),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Empat faktor ini digabung sesuai pengaruhnya.',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: palette.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        for (final criterion in SawCriterion.values)
                          _FactorWeightRow(criterion: criterion),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'Kebutuhan pokok tetap dihitung. Makin penting kebutuhannya, '
                          'makin kecil dorongan untuk memangkas kategori itu.',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: palette.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Angka 0–1 dipakai untuk membandingkan. Contoh: 0,80 berarti '
                          '80% dari nilai tertinggi pada faktor itu. Skor akhir juga 0–1: '
                          'makin dekat 1, makin perlu diperhatikan.',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: palette.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          'Rincian angka per kategori',
                          style: AppTextStyles.titleMedium.copyWith(
                            color: palette.textPrimary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Nilai asli, lalu nilai 0–1.',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: palette.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        _CalculationDetails(results: widget.results),
                      ],
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

class _FactorWeightRow extends StatelessWidget {
  const _FactorWeightRow({required this.criterion});

  final SawCriterion criterion;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _factorLabel(criterion),
                  style: AppTextStyles.bodyMedium.copyWith(color: palette.textPrimary),
                ),
                Text(
                  _factorHint(criterion),
                  style: AppTextStyles.caption.copyWith(color: palette.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            '${_weightFormat.format(criterion.weight * 100)}%',
            style: AppTextStyles.amountMedium.copyWith(color: palette.textPrimary),
          ),
        ],
      ),
    );
  }
}

class _CalculationDetails extends StatelessWidget {
  const _CalculationDetails({required this.results});

  final List<SawResult> results;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 680) {
          return _CalculationTable(results: results);
        }
        return Column(
          children: [for (final result in results) _CalculationCard(result: result)],
        );
      },
    );
  }
}

class _CalculationCard extends StatelessWidget {
  const _CalculationCard({required this.result});

  final SawResult result;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: palette.sheet,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  result.alternative.name,
                  style: AppTextStyles.bodyLarge.copyWith(color: palette.textPrimary),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _scoreFormat.format(result.score),
                    style: AppTextStyles.amountMedium.copyWith(
                      color: palette.textPrimary,
                    ),
                  ),
                  Text(
                    'skor',
                    style: AppTextStyles.caption.copyWith(color: palette.textSecondary),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final criterion in SawCriterion.values)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 76,
                    child: Text(
                      _factorShortLabel(criterion),
                      style: AppTextStyles.bodySmall.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      _rawValue(criterion, result),
                      style: AppTextStyles.bodySmall.copyWith(color: palette.textPrimary),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    _scoreFormat.format(result.normalised[criterion]!),
                    style: AppTextStyles.bodySmall.copyWith(color: palette.textSecondary),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _CalculationTable extends StatelessWidget {
  const _CalculationTable({required this.results});

  final List<SawResult> results;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Table(
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      columnWidths: const {
        0: FixedColumnWidth(156),
        1: FixedColumnWidth(104),
        2: FixedColumnWidth(104),
        3: FixedColumnWidth(104),
        4: FixedColumnWidth(104),
        5: FixedColumnWidth(96),
      },
      border: TableBorder(
        top: BorderSide(color: palette.hairline),
        bottom: BorderSide(color: palette.hairline),
        horizontalInside: BorderSide(color: palette.hairline),
      ),
      children: [
        TableRow(
          decoration: BoxDecoration(color: palette.segmentTrack),
          children: [
            _headerCell(context, 'Kategori'),
            _headerCell(context, 'Porsi'),
            _headerCell(context, 'Kenaikan'),
            _headerCell(context, 'Frekuensi'),
            _headerCell(context, 'Kebutuhan'),
            _headerCell(context, 'Skor'),
          ],
        ),
        for (final result in results)
          TableRow(
            children: [
              _textCell(context, result.alternative.name),
              for (final criterion in SawCriterion.values)
                _valueCell(context, criterion, result),
              _textCell(context, _scoreFormat.format(result.score)),
            ],
          ),
      ],
    );
  }

  Widget _headerCell(BuildContext context, String text) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.sm,
      vertical: AppSpacing.sm,
    ),
    child: Text(
      text,
      style: AppTextStyles.caption.copyWith(
        color: context.palette.textSecondary,
        fontWeight: FontWeight.w700,
      ),
    ),
  );

  Widget _textCell(BuildContext context, String text) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.sm,
      vertical: AppSpacing.sm,
    ),
    child: Text(
      text,
      style: AppTextStyles.bodySmall.copyWith(color: context.palette.textPrimary),
    ),
  );

  Widget _valueCell(BuildContext context, SawCriterion criterion, SawResult result) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _rawValue(criterion, result, compact: true),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodySmall.copyWith(color: context.palette.textPrimary),
          ),
          Text(
            _scoreFormat.format(result.normalised[criterion]!),
            style: AppTextStyles.caption.copyWith(color: context.palette.textSecondary),
          ),
        ],
      ),
    );
  }
}

String _factorLabel(SawCriterion criterion) => switch (criterion) {
  SawCriterion.share => 'Porsi pengeluaran',
  SawCriterion.increase => 'Kenaikan dari bulan lalu',
  SawCriterion.frequency => 'Frekuensi transaksi',
  SawCriterion.necessity => 'Tingkat kebutuhan',
};

String _factorHint(SawCriterion criterion) => switch (criterion) {
  SawCriterion.share => 'Bagian dari total belanja',
  SawCriterion.increase => 'Selisih dengan bulan sebelumnya',
  SawCriterion.frequency => 'Seberapa sering kategori dipakai',
  SawCriterion.necessity => 'Seberapa penting kategori ini',
};

String _factorShortLabel(SawCriterion criterion) => switch (criterion) {
  SawCriterion.share => 'Porsi',
  SawCriterion.increase => 'Kenaikan',
  SawCriterion.frequency => 'Frekuensi',
  SawCriterion.necessity => 'Kebutuhan',
};

String _rawValue(SawCriterion criterion, SawResult result, {bool compact = false}) {
  final value = result.raw[criterion]!;
  return switch (criterion) {
    SawCriterion.share => _shareFormat.format(value),
    SawCriterion.increase => formatRupiah(value.toInt()),
    SawCriterion.frequency =>
      compact ? '${value.toInt()}×' : '${value.toInt()} transaksi',
    SawCriterion.necessity =>
      compact ? '${value.toInt()}/5' : necessityLabel(value.toInt()),
  };
}
