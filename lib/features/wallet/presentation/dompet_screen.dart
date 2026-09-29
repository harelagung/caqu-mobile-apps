import 'package:caqu/core/utils/currency_format.dart';
import 'package:caqu/design/app_colors.dart';
import 'package:caqu/design/app_spacing.dart';
import 'package:caqu/design/app_text_styles.dart';
import 'package:caqu/features/wallet/domain/wallet.dart';
import 'package:caqu/features/wallet/presentation/wallet_providers.dart';
import 'package:caqu/widgets/empty_state.dart';
import 'package:caqu/widgets/error_state.dart';
import 'package:caqu/widgets/sheet_back_button.dart';
import 'package:caqu/widgets/sheet_screen.dart';
import 'package:caqu/widgets/sub_route_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Where the money stands. A pushed route, not a fourth tab, so the bottom bar stays visible
/// with the Home slot active underneath — see `DESIGN.md` §5.7.
class DompetScreen extends ConsumerWidget {
  const DompetScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balance = ref.watch(balanceProvider);
    final wallets = ref.watch(walletListProvider);
    return SubRouteScaffold(
      child: SheetScreen(
        title: 'Dompet',
        leading: const SheetBackButton(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSizes.screenPadding,
            AppSpacing.lg,
            AppSizes.screenPadding,
            AppSpacing.xxl,
          ),
          children: [
            _Balance(balance: balance),
            const SizedBox(height: AppSpacing.xl),
            wallets.when(
              loading: () => const _WalletSkeleton(),
              error: (error, stack) => Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxl),
                child: ErrorState(
                  message: 'Dompet tidak bisa dibaca dari penyimpanan.',
                  onRetry: () => ref.invalidate(walletListProvider),
                ),
              ),
              data: (rows) => _WalletList(rows: rows),
            ),
          ],
        ),
      ),
    );
  }
}

class _Balance extends ConsumerWidget {
  const _Balance({required this.balance});

  final AsyncValue<int> balance;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return balance.when(
      loading: () => const _BalanceSkeleton(),
      error: (error, stack) => Row(
        children: [
          Expanded(
            child: Text(
              'Saldo tidak bisa dihitung',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textOnDarkSecondary,
              ),
            ),
          ),
          TextButton(
            onPressed: () => ref.invalidate(balanceProvider),
            style: TextButton.styleFrom(foregroundColor: AppColors.peachBackground),
            child: const Text('Coba lagi'),
          ),
        ],
      ),
      data: (value) {
        final negative = value < 0;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Saldo',
              style: AppTextStyles.caption.copyWith(color: AppColors.textOnDarkSecondary),
            ),
            const SizedBox(height: AppSpacing.xs),
            // A negative balance renders as negative. Clamping it to zero would tell a user who
            // is in debt that they are not.
            Text(
              formatRupiahBalance(value),
              style: AppTextStyles.amountLarge.copyWith(
                color: negative ? AppColors.expenseNegative : AppColors.neutralAmount,
              ),
            ),
          ],
        );
      },
    );
  }
}

/// A `ListView` even with one seeded wallet, so a second wallet is a data change and not a
/// restructure.
class _WalletList extends StatelessWidget {
  const _WalletList({required this.rows});

  final List<Wallet> rows;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
        child: EmptyState(
          icon: Icons.account_balance_wallet_outlined,
          title: 'Belum ada dompet',
          body: 'Tidak ada dompet tersimpan di perangkat ini.',
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Dompet', style: AppTextStyles.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        for (final wallet in rows) _WalletRow(wallet: wallet),
      ],
    );
  }
}

class _WalletRow extends StatelessWidget {
  const _WalletRow({required this.wallet});

  final Wallet wallet;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: AppSizes.menuRowHeight),
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.darkSheetElevated,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.account_balance_wallet_outlined,
            color: AppColors.textOnDarkSecondary,
            size: 20,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              wallet.nama,
              style: AppTextStyles.bodyLarge.copyWith(color: AppColors.textOnDarkPrimary),
            ),
          ),
          Text(
            formatRupiah(wallet.saldo),
            style: AppTextStyles.amountMedium.copyWith(
              color: AppColors.textOnDarkSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _BalanceSkeleton extends StatelessWidget {
  const _BalanceSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 48,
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
      ],
    );
  }
}

class _WalletSkeleton extends StatelessWidget {
  const _WalletSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < 2; i++)
          Container(
            height: AppSizes.menuRowHeight,
            margin: const EdgeInsets.only(bottom: AppSpacing.sm),
            decoration: BoxDecoration(
              color: AppColors.darkSheetElevated,
              borderRadius: BorderRadius.circular(AppRadius.card),
            ),
          ),
      ],
    );
  }
}
