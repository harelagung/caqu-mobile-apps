import 'package:caqu/core/db/database_providers.dart';
import 'package:caqu/design/app_colors.dart';
import 'package:caqu/design/app_spacing.dart';
import 'package:caqu/design/app_text_styles.dart';
import 'package:caqu/features/auth/presentation/auth_providers.dart';
import 'package:caqu/features/category/presentation/category_providers.dart';
import 'package:caqu/features/report/presentation/report_providers.dart';
import 'package:caqu/features/transaction/presentation/transaction_providers.dart';
import 'package:caqu/features/wallet/presentation/wallet_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _pinLength = 4;
const _errorLineHeight = 20.0;

/// The one place a PIN guards a destructive action rather than the app, because it is what
/// separates a mis-tap from a lost history. Resolves to true only when the wipe actually ran.
Future<void> showResetDataDialog(BuildContext context) async {
  final done = await showDialog<bool>(
    context: context,
    builder: (_) => const _ResetDataDialog(),
  );
  if (done != true || !context.mounted) return;
  ScaffoldMessenger.of(context)
      .showSnackBar(const SnackBar(content: Text('Semua data berhasil dihapus')));
}

class _ResetDataDialog extends ConsumerStatefulWidget {
  const _ResetDataDialog();

  @override
  ConsumerState<_ResetDataDialog> createState() => _ResetDataDialogState();
}

class _ResetDataDialogState extends ConsumerState<_ResetDataDialog> {
  final _pin = TextEditingController();
  String _error = '';
  bool _busy = false;

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    if (_busy) return;
    if (_pin.text.length != _pinLength) {
      setState(() => _error = 'Masukkan 4 digit PIN');
      return;
    }
    setState(() {
      _busy = true;
      _error = '';
    });
    final result = await AsyncValue.guard(() async {
      if (!await ref.read(pinRepositoryProvider).verifyPin(_pin.text)) return false;
      await ref.read(appDatabaseProvider).clearAllData();
      await ref.read(profileRepositoryProvider).clearProfile();
      _invalidateReads(ref);
      return true;
    });
    if (!mounted) return;
    if (result.value != true) {
      setState(() {
        _busy = false;
        _error = result.hasError ? 'Gagal menghapus data' : 'PIN salah';
      });
      return;
    }
    _pin.clear();
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Hapus Semua Data'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Semua transaksi, setiap kategori di luar 8 kategori bawaan, dompet, nama, dan '
            'warna avatar akan dihapus. Tindakan ini tidak dapat dibatalkan.',
            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textOnDarkPrimary),
          ),
          const SizedBox(height: AppSpacing.lg),
          TextField(
            controller: _pin,
            autofocus: true,
            enabled: !_busy,
            obscureText: true,
            keyboardType: TextInputType.number,
            maxLength: _pinLength,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(labelText: 'PIN 4 digit', counterText: ''),
            onChanged: (_) {
              if (_error.isNotEmpty) setState(() => _error = '');
            },
            onSubmitted: (_) => _confirm(),
          ),
          const SizedBox(height: AppSpacing.xs),
          SizedBox(
            height: _errorLineHeight,
            child: Text(
              _error,
              style: AppTextStyles.caption.copyWith(color: AppColors.expenseNegative),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          style: TextButton.styleFrom(foregroundColor: AppColors.textOnDarkSecondary),
          child: const Text('Batal'),
        ),
        TextButton(
          onPressed: _busy ? null : _confirm,
          style: TextButton.styleFrom(foregroundColor: AppColors.expenseNegative),
          child: const Text('Hapus'),
        ),
      ],
    );
  }
}

/// Every read that could still be holding a row the wipe removed. The list providers cascade to
/// what watches them, so only the leaves are named.
void _invalidateReads(WidgetRef ref) {
  ref.invalidate(categoryListProvider);
  ref.invalidate(categoryCountsProvider);
  ref.invalidate(transactionListProvider);
  ref.invalidate(recentTransactionsProvider);
  ref.invalidate(hasSampleDataProvider);
  ref.invalidate(monthlySummaryProvider);
  ref.invalidate(categoryBreakdownProvider);
  ref.invalidate(walletListProvider);
  ref.invalidate(balanceProvider);
  ref.invalidate(userNameProvider);
  ref.invalidate(avatarColorProvider);
}
