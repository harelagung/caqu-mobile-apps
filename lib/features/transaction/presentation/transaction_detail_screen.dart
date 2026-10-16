import 'package:caqu/core/utils/currency_format.dart';
import 'package:caqu/core/utils/date_format.dart';
import 'package:caqu/design/app_colors.dart';
import 'package:caqu/design/app_palette.dart';
import 'package:caqu/design/app_spacing.dart';
import 'package:caqu/design/app_text_styles.dart';
import 'package:caqu/design/category_style.dart';
import 'package:caqu/features/transaction/domain/transaction.dart';
import 'package:caqu/features/transaction/domain/transaction_item.dart';
import 'package:caqu/features/transaction/presentation/transaction_items_page.dart';
import 'package:caqu/features/transaction/presentation/transaction_providers.dart';
import 'package:caqu/widgets/confirm_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'transaction_form_screen.dart';

final transactionDetailProvider = FutureProvider.family<Transaction?, int>(
  (ref, id) => ref.watch(transactionRepositoryProvider).getById(id),
  retry: (count, error) => null,
);

/// Q_ITEMS. A transaction with no items renders no section, not an error: most rows
/// have no items and a permanent empty box would tax every detail view for the few
/// that do. See `DESIGN.md` §5.5.
final transactionItemsProvider = FutureProvider.family<List<TransactionItem>, int>(
  (ref, id) => ref.watch(transactionRepositoryProvider).itemsFor(id),
  retry: (count, error) => null,
);

/// Mode C, read-only. Edit and Delete are the only actions.
class TransactionDetailScreen extends ConsumerWidget {
  const TransactionDetailScreen({required this.transactionId, super.key});

  final int transactionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(transactionDetailProvider(transactionId));
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Detail'),
          actions: [
            detail.when(
              loading: () => const SizedBox.shrink(),
              error: (_, _) => const SizedBox.shrink(),
              data: (tx) => tx == null
                  ? const SizedBox.shrink()
                  : IconButton(
                      tooltip: 'Hapus',
                      icon: const Icon(Icons.delete_outline),
                      color: context.palette.expenseNegative,
                      onPressed: () => _confirmDelete(context, ref, tx),
                    ),
            ),
          ],
        ),
        body: detail.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stack) => const _DetailError(),
          data: (transaction) => transaction == null
              ? const _DetailMissing()
              : _Body(transaction: transaction, transactionId: transactionId),
        ),
      ),
    );
  }

  /// The confirmation is the safety net here, so there is no undo afterwards. The delete still
  /// goes through the list notifier rather than the repository, so the list behind this screen
  /// loses the row without a second query.
  Future<void> _confirmDelete(BuildContext context, WidgetRef ref, Transaction t) async {
    final confirmed = await showConfirmDialog(
      context: context,
      title: 'Hapus transaksi?',
      body: '"${t.judul}" akan dihapus permanen.',
      confirmLabel: 'Hapus',
      destructiveColor: context.palette.expenseNegative,
    );
    if (confirmed != true || !context.mounted) return;
    final deleted = await ref.read(transactionListProvider.notifier).softDelete(t);
    if (!context.mounted) return;
    if (deleted == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Transaksi gagal dihapus')));
      return;
    }
    Navigator.of(context).pop();
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.transaction, required this.transactionId});

  final Transaction transaction;
  final int transactionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isIncome = transaction.tipe.isIncome;
    final palette = context.palette;
    final accent = isIncome ? palette.incomePositive : palette.expenseNegative;
    final style = styleFor(
      transaction.kategoriColorValue ?? AppColors.categoryLainnya.toARGB32(),
      transaction.kategoriIconCode ?? styleLainnya.icon.codePoint,
    );

    return ListView(
      padding: const EdgeInsets.all(AppSizes.screenPadding),
      children: [
        Center(
          child: Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: style.tiledBackground(context),
              borderRadius: BorderRadius.circular(AppRadius.tile),
            ),
            child: Icon(style.icon, color: style.ink(context), size: 30),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          transaction.judul,
          textAlign: TextAlign.center,
          style: AppTextStyles.titleLarge.copyWith(color: palette.textPrimary),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          formatRupiahSigned(transaction.nominal, isIncome: isIncome),
          textAlign: TextAlign.center,
          style: AppTextStyles.displayHeading.copyWith(color: accent),
        ),
        const SizedBox(height: AppSpacing.xl),
        // The category row only for an expense, for the same reason the form only asks there.
        // Both rows are unconditional otherwise: a detached wallet is a real state, not a
        // missing one, and hiding the row would hide it.
        if (!isIncome)
          _Row(label: 'Kategori', value: transaction.kategoriNama ?? 'Tanpa Kategori'),
        _Row(label: 'Dompet', value: transaction.dompetNama ?? 'Tanpa dompet'),
        _Row(
          label: 'Tanggal',
          value: formatTanggalPanjang(
            DateTime.fromMillisecondsSinceEpoch(transaction.tanggal),
          ),
        ),
        _Row(label: 'Tipe', value: isIncome ? 'Pemasukan' : 'Pengeluaran'),
        if (transaction.catatan case final note? when note.trim().isNotEmpty)
          _Row(label: 'Catatan', value: note),
        _ItemsTrigger(transactionId: transactionId),
        const SizedBox(height: AppSpacing.xl),
        FilledButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => TransactionFormScreen(
                presetType: transaction.tipe,
                transaction: transaction,
              ),
            ),
          ),
          style: FilledButton.styleFrom(
            backgroundColor: palette.focusBorder,
            foregroundColor: palette.focusForeground,
            minimumSize: const Size.fromHeight(52),
            textStyle: AppTextStyles.titleMedium,
          ),
          child: const Text('Edit'),
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: AppTextStyles.bodyMedium.copyWith(
                color: context.palette.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTextStyles.bodyMedium.copyWith(
                color: context.palette.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailMissing extends StatelessWidget {
  const _DetailMissing();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        'Transaksi tidak ditemukan',
        style: AppTextStyles.bodyMedium.copyWith(color: context.palette.textSecondary),
      ),
    );
  }
}

class _DetailError extends StatelessWidget {
  const _DetailError();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        'Gagal memuat transaksi',
        style: AppTextStyles.bodyMedium.copyWith(color: context.palette.expenseNegative),
      ),
    );
  }
}

class _ItemsTrigger extends ConsumerWidget {
  const _ItemsTrigger({required this.transactionId});

  final int transactionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(transactionItemsProvider(transactionId));
    return items.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (rows) {
        if (rows.isEmpty) return const SizedBox.shrink();
        final sum = formatRupiah(TransactionItem.sum(rows));
        return InkWell(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => TransactionItemsPage.view(initialItems: rows),
            ),
          ),
          borderRadius: BorderRadius.circular(AppRadius.card),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Rincian (${rows.length})',
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: context.palette.textPrimary,
                        ),
                      ),
                      Text(
                        'Jumlah rincian $sum',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: context.palette.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, size: 20, color: context.palette.textSecondary),
              ],
            ),
          ),
        );
      },
    );
  }
}
