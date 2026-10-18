import 'package:caqu/core/utils/currency_format.dart';
import 'package:caqu/design/app_palette.dart';
import 'package:caqu/design/app_spacing.dart';
import 'package:caqu/design/app_text_styles.dart';
import 'package:caqu/features/wallet/domain/wallet.dart';
import 'package:caqu/features/wallet/presentation/wallet_name_dialog.dart';
import 'package:caqu/features/wallet/presentation/wallet_providers.dart';
import 'package:caqu/widgets/app_bottom_nav_bar.dart';
import 'package:caqu/widgets/confirm_dialog.dart';
import 'package:caqu/widgets/empty_state.dart';
import 'package:caqu/widgets/error_state.dart';
import 'package:caqu/widgets/sheet_back_button.dart';
import 'package:caqu/widgets/sheet_screen.dart';
import 'package:caqu/widgets/sub_route_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Where the money stands, and which wallets it stands in. A pushed route, not a fourth tab, so
/// the bottom bar stays visible with the Home slot active underneath — see `DESIGN.md` §5.7.
class DompetScreen extends ConsumerWidget {
  const DompetScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balance = ref.watch(balanceProvider);
    final wallets = ref.watch(walletListProvider);
    final unattached = ref.watch(unattachedBalanceProvider);
    return SubRouteScaffold(
      child: SheetScreen(
        title: 'Dompet',
        leading: const SheetBackButton(),
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            AppSizes.screenPadding,
            AppSpacing.lg,
            AppSizes.screenPadding,
            navBarClearance(context) + AppSpacing.xxl,
          ),
          children: [
            _Balance(balance: balance),
            wallets.when(
              loading: () => const _WalletSkeleton(),
              error: (error, stack) => Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxl),
                child: ErrorState(
                  message: 'Dompet tidak bisa dibaca dari penyimpanan.',
                  onRetry: () => ref.invalidate(walletListProvider),
                ),
              ),
              data: (rows) => _WalletList(rows: rows, unattached: unattached),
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
      error: (error, stack) {
        final palette = context.palette;
        return Row(
          children: [
            Expanded(
              child: Text(
                'Saldo tidak bisa dihitung',
                style: AppTextStyles.bodyMedium.copyWith(color: palette.textSecondary),
              ),
            ),
            TextButton(
              onPressed: () => ref.invalidate(balanceProvider),
              style: TextButton.styleFrom(foregroundColor: palette.focusBorder),
              child: const Text('Coba lagi'),
            ),
          ],
        );
      },
      data: (value) {
        final negative = value < 0;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Saldo',
              style: AppTextStyles.caption.copyWith(color: context.palette.textSecondary),
            ),
            const SizedBox(height: AppSpacing.xs),
            // A negative balance renders as negative. Clamping it to zero would tell a user who
            // is in debt that they are not.
            Text(
              formatRupiahBalance(value),
              style: AppTextStyles.amountLarge.copyWith(
                color: negative
                    ? context.palette.expenseNegative
                    : context.palette.textPrimary,
              ),
            ),
          ],
        );
      },
    );
  }
}

/// A `ListView` screen that is a list because the user fills it: every wallet here was created
/// here, and the transaction form's `Dompet` row offers the same dialog when the list is empty.
class _WalletList extends ConsumerWidget {
  const _WalletList({required this.rows, required this.unattached});

  final List<Wallet> rows;
  final AsyncValue<int> unattached;

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final nama = await showWalletNameDialog(context);
    if (nama == null) return;
    await ref.read(walletRepositoryProvider).insert(nama);
    ref.invalidate(walletListProvider);
  }

  Future<void> _rename(BuildContext context, WidgetRef ref, Wallet wallet) async {
    final nama = await showWalletNameDialog(context, initialName: wallet.nama);
    if (nama == null || nama == wallet.nama) return;
    await ref.read(walletRepositoryProvider).update(wallet.id, nama);
    ref.invalidate(walletListProvider);
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, Wallet wallet) async {
    final repository = ref.read(walletRepositoryProvider);
    // Counted now rather than from the list, for the same reason the category dialog counts now:
    // the dialog must not understate what it is about to detach.
    final attached = await repository.countTransactions(wallet.id);
    if (!context.mounted) return;
    final confirmed = await showConfirmDialog(
      context: context,
      title: 'Hapus dompet "${wallet.nama}"?',
      body: attached == 0
          ? 'Dompet ini belum dipakai transaksi apa pun.'
          : '$attached transaksi akan kehilangan dompetnya. Transaksinya tidak dihapus, '
                'hanya pindah ke "Tanpa dompet".',
      confirmLabel: 'Hapus',
      destructiveColor: context.palette.expenseNegative,
    );
    if (confirmed != true) return;
    await repository.delete(wallet.id);
    // The rows' subtitles change too, not just the wallet list: a detached transaction renders
    // its wallet name, and the Riwayat list caches that name.
    ref.invalidate(walletListProvider);
    ref.invalidate(unattachedBalanceProvider);
  }

  Future<void> _actions(BuildContext context, WidgetRef ref, Wallet wallet) async {
    final action = await showModalBottomSheet<_WalletAction>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              onTap: () => Navigator.of(context).pop(_WalletAction.rename),
              leading: Icon(Icons.edit_outlined, color: context.palette.textPrimary),
              title: Text(
                'Ubah nama',
                style: AppTextStyles.bodyLarge.copyWith(
                  color: context.palette.textPrimary,
                ),
              ),
            ),
            ListTile(
              onTap: () => Navigator.of(context).pop(_WalletAction.delete),
              leading: Icon(Icons.delete_outline, color: context.palette.expenseNegative),
              title: Text(
                'Hapus dompet',
                style: AppTextStyles.bodyLarge.copyWith(
                  color: context.palette.expenseNegative,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      ),
    );
    if (action == null || !context.mounted) return;
    switch (action) {
      case _WalletAction.rename:
        await _rename(context, ref, wallet);
      case _WalletAction.delete:
        await _delete(context, ref, wallet);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orphan = unattached.value ?? 0;
    if (rows.isEmpty && orphan == 0) {
      return Padding(
        padding: const EdgeInsets.only(top: AppSpacing.lg),
        child: EmptyState(
          icon: Icons.account_balance_wallet_outlined,
          title: 'Belum ada dompet',
          body: 'Buat dompet dulu supaya pemasukan dan pengeluaran punya tempat.',
          actionLabel: 'Tambah Dompet',
          onAction: () => _create(context, ref),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (rows.isNotEmpty) ...[
            Text('Dompet', style: AppTextStyles.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            for (final wallet in rows)
              _WalletRow(wallet: wallet, onTap: () => _actions(context, ref, wallet)),
          ],
          // The remainder, so the rows add up to the balance above. Detached by a delete, or
          // written before the picker existed. Mirrors "Tanpa Kategori" in the Riwayat list, and
          // it is rendered even with no wallets left — deleting the last one moves the money
          // here, and hiding it would leave the balance above unexplained.
          if (orphan != 0) _UnattachedRow(balance: orphan),
          const SizedBox(height: AppSpacing.sm),
          _AddWalletButton(onTap: () => _create(context, ref)),
        ],
      ),
    );
  }
}

enum _WalletAction { rename, delete }

class _AddWalletButton extends StatelessWidget {
  const _AddWalletButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: onTap,
        icon: const Icon(Icons.add, size: 20),
        label: const Text('Tambah Dompet'),
        style: FilledButton.styleFrom(
          backgroundColor: Colors.transparent,
          foregroundColor: context.palette.focusBorder,
          minimumSize: const Size.fromHeight(AppSizes.minTouchTarget + 4),
          side: BorderSide(color: context.palette.focusBorder),
        ),
      ),
    );
  }
}

class _WalletRow extends StatelessWidget {
  const _WalletRow({required this.wallet, required this.onTap});

  final Wallet wallet;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final negative = wallet.saldo < 0;
    return _RowShell(
      onTap: onTap,
      icon: Icons.account_balance_wallet_outlined,
      label: wallet.nama,
      amount: wallet.saldo,
      amountColor: negative
          ? context.palette.expenseNegative
          : context.palette.textSecondary,
      trailing: true,
    );
  }
}

class _UnattachedRow extends StatelessWidget {
  const _UnattachedRow({required this.balance});

  final int balance;

  @override
  Widget build(BuildContext context) {
    return _RowShell(
      onTap: null,
      icon: Icons.help_outline,
      label: 'Tanpa dompet',
      amount: balance,
      amountColor: context.palette.textSecondary,
      trailing: false,
    );
  }
}

/// One row's frame and typography. The two rows that use it differ in icon, label, amount colour
/// and whether they do anything when tapped, which is less than the shape they share.
class _RowShell extends StatelessWidget {
  const _RowShell({
    required this.onTap,
    required this.icon,
    required this.label,
    required this.amount,
    required this.amountColor,
    required this.trailing,
  });

  final VoidCallback? onTap;
  final IconData icon;
  final String label;
  final int amount;
  final Color amountColor;

  /// A chevron only where there is a sheet to open. On the unattached row it would promise a
  /// choice that does not exist.
  final bool trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.card),
          boxShadow: [context.palette.cardShadow],
        ),
        child: Material(
          color: context.palette.sheetElevated,
          borderRadius: BorderRadius.circular(AppRadius.card),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadius.card),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppSizes.menuRowHeight - 2 * AppSpacing.sm,
                ),
                child: Row(
                  children: [
                    Icon(icon, color: context.palette.textSecondary, size: 20),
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
                    if (trailing) ...[
                      const SizedBox(width: AppSpacing.sm),
                      Icon(
                        Icons.chevron_right,
                        size: 20,
                        color: context.palette.textSecondary,
                      ),
                    ],
                    Text(
                      formatRupiah(amount),
                      style: AppTextStyles.amountMedium.copyWith(color: amountColor),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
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
            color: context.palette.hairline,
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          width: 180,
          height: 24,
          decoration: BoxDecoration(
            color: context.palette.hairline,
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
              color: context.palette.hairline,
              borderRadius: BorderRadius.circular(AppRadius.card),
            ),
          ),
      ],
    );
  }
}
