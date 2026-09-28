import 'package:caqu/core/utils/currency_format.dart';
import 'package:caqu/design/app_colors.dart';
import 'package:caqu/design/app_spacing.dart';
import 'package:caqu/design/app_text_styles.dart';
import 'package:caqu/features/report/presentation/laporan_screen.dart';
import 'package:caqu/features/transaction/domain/transaction.dart';
import 'package:caqu/features/transaction/presentation/transaction_providers.dart';
import 'package:caqu/features/wallet/presentation/dompet_screen.dart';
import 'package:caqu/widgets/app_shell.dart';
import 'package:caqu/widgets/category_tile.dart';
import 'package:caqu/widgets/empty_state.dart';
import 'package:caqu/widgets/error_state.dart';
import 'package:caqu/widgets/recent_transaction_tile.dart';
import 'package:caqu/widgets/transaction_search_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'transaction_form_screen.dart';
import 'transaction_detail_screen.dart';

/// The top inset is padding rather than a [SafeArea] so the peach gradient reaches the status
/// bar, and [SystemUiOverlayStyle.dark] keeps the status bar icons readable on it. Do not swap
/// either one back.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Search narrows the shared filter and jumps to the list, because a result the user has to go
  /// find is not a result. `recent` is deliberately not refreshed: it is the three newest overall,
  /// not a search result, so a search term must not narrow it.
  void _submitSearch(String term) {
    ref.read(transactionFilterProvider.notifier).setSearch(term);
    ref.read(selectedTabProvider.notifier).select(1);
  }

  void _openForm(TransactionType type) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => TransactionFormScreen(presetType: type)));

  @override
  Widget build(BuildContext context) {
    final recent = ref.watch(recentTransactionsProvider);
    final hasSamples = ref
        .watch(hasSampleDataProvider)
        .when(
          data: (value) => value,
          loading: () => false,
          error: (error, stack) => false,
        );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: AppColors.peachCanvasGradient,
              borderRadius: BorderRadius.vertical(
                bottom: Radius.circular(AppRadius.sheetTop),
              ),
            ),
            child: Padding(
              padding: EdgeInsets.only(
                top: MediaQuery.paddingOf(context).top + AppSpacing.md,
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: AppSizes.screenPadding),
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
                      accent: AppColors.expenseOnPeach,
                      label: 'Pengeluaran',
                      onTap: () => _openForm(TransactionType.expense),
                    ),
                    CategoryTile(
                      icon: Icons.arrow_downward,
                      accent: AppColors.incomeOnPeach,
                      label: 'Pemasukan',
                      onTap: () => _openForm(TransactionType.income),
                    ),
                    CategoryTile(
                      icon: Icons.account_balance_wallet,
                      accent: AppColors.textOnDarkPrimary,
                      label: 'Dompet',
                      onTap: () => Navigator.of(context)
                          .push(MaterialPageRoute(builder: (_) => const DompetScreen())),
                    ),
                    CategoryTile(
                      icon: Icons.bar_chart,
                      accent: AppColors.textOnDarkPrimary,
                      label: 'Laporan',
                      onTap: () => Navigator.of(context)
                          .push(MaterialPageRoute(builder: (_) => const LaporanScreen())),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: Container(
              color: AppColors.darkSheet,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: AppSpacing.xl),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: AppSizes.screenPadding),
                      child: TransactionSearchBar(
                        controller: _searchController,
                        onSubmitted: _submitSearch,
                        trailing: const SizedBox.shrink(),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: AppSizes.screenPadding),
                      child: Text(
                        'Transaksi Terbaru',
                        style: AppTextStyles.titleMedium.copyWith(
                          color: AppColors.textOnDarkPrimary,
                        ),
                      ),
                    ),
                    if (hasSamples) ...[
                      const SizedBox(height: AppSpacing.sm),
                      const _SampleDataChip(),
                    ],
                    const SizedBox(height: AppSpacing.sm),
                    recent.when(
                      loading: () => const _RecentPlaceholder(),
                      error: (error, stack) => ErrorState(
                        message: 'Transaksi terbaru gagal dimuat dari penyimpanan.',
                        canvas: StateCanvas.dark,
                        onRetry: () => ref.invalidate(recentTransactionsProvider),
                      ),
                      data: (rows) => rows.isEmpty
                          ? EmptyState(
                              icon: Icons.receipt_long_outlined,
                              title: 'Belum ada transaksi',
                              body: 'Catatan pengeluaran dan pemasukanmu akan muncul di sini.',
                              actionLabel: 'Catat pengeluaran',
                              canvas: StateCanvas.dark,
                              onAction: () => _openForm(TransactionType.expense),
                            )
                          : Column(
                              children: [
                                for (final row in rows)
                                  RecentTransactionTile(
                                    title: row.judul,
                                    subtitle:
                                        '${row.kategoriNama ?? 'Tanpa Kategori'} • ${formatRupiah(row.nominal)}',
                                    onTap: () => Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => TransactionDetailScreen(
                                          transactionId: row.id,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SampleDataChip extends StatelessWidget {
  const _SampleDataChip();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: AppColors.textOnDarkPrimary.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Text(
          'Data contoh',
          style: AppTextStyles.caption.copyWith(color: AppColors.textOnDarkPrimary),
        ),
      ),
    );
  }
}

class _RecentPlaceholder extends StatelessWidget {
  const _RecentPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < 3; i++)
          const SizedBox(
            height: AppSizes.listRowMinHeight,
            child: Center(
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.textOnDarkSecondary,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
