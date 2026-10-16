import 'package:caqu/core/db/database_providers.dart';
import 'package:caqu/design/app_palette.dart';
import 'package:caqu/design/app_spacing.dart';
import 'package:caqu/design/app_text_styles.dart';
import 'package:caqu/features/auth/presentation/auth_providers.dart';
import 'package:caqu/features/category/presentation/category_providers.dart';
import 'package:caqu/features/transaction/presentation/transaction_providers.dart';
import 'package:caqu/features/wallet/presentation/wallet_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _pinLength = 4;
const _errorLineHeight = 20.0;

/// The one place a PIN guards a destructive action rather than the app, so a mis-tap cannot take a
/// history with it. Resolves to true only when the wipe actually ran. With the app lock off there
/// is no PIN to guard it, the field goes away, and the dialog says why in as many words.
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

  /// Read once when the dialog opens. The toggle lives on the same screen but behind this dialog,
  /// so it cannot change underneath the answer being given.
  bool _pinRequired = true;

  @override
  void initState() {
    super.initState();
    _pinRequired = ref.read(pinConfiguredProvider).value == true;
  }

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    if (_busy) return;
    if (_pinRequired && _pin.text.length != _pinLength) {
      setState(() => _error = 'Masukkan 4 digit PIN');
      return;
    }
    setState(() {
      _busy = true;
      _error = '';
    });
    final result = await AsyncValue.guard(() async {
      if (_pinRequired && !await ref.read(pinRepositoryProvider).verifyPin(_pin.text)) {
        return false;
      }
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
      title: Text(
        'Hapus Semua Data',
        style: AppTextStyles.titleMedium.copyWith(color: context.palette.textPrimary),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Semua transaksi, setiap kategori di luar 8 kategori bawaan, dompet, nama, dan '
            'warna avatar akan dihapus. Tindakan ini tidak dapat dibatalkan.',
            style: AppTextStyles.bodyMedium.copyWith(color: context.palette.textPrimary),
          ),
          // With no PIN there is nothing that could separate a mis-tap from a lost history, so
          // asking for one would only be a field that rejects every entry. Say so rather than
          // leaving the user wondering why the dialog refuses to open.
          if (!_pinRequired) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Kunci Aplikasi sedang mati, jadi tidak ada PIN untuk diminta. Siapa pun yang '
              'memegang ponsel ini bisa menghapus data ini.',
              style: AppTextStyles.bodySmall.copyWith(
                color: context.palette.textSecondary,
              ),
            ),
          ],
          if (_pinRequired) ...[
            const SizedBox(height: AppSpacing.lg),
            TextField(
              controller: _pin,
              autofocus: true,
              enabled: !_busy,
              obscureText: true,
              keyboardType: TextInputType.number,
              maxLength: _pinLength,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'PIN 4 digit',
                counterText: '',
              ),
              onChanged: (_) {
                if (_error.isNotEmpty) setState(() => _error = '');
              },
              onSubmitted: (_) => _confirm(),
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          SizedBox(
            height: _errorLineHeight,
            child: Text(
              _error,
              style: AppTextStyles.caption.copyWith(
                color: context.palette.expenseNegative,
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          style: TextButton.styleFrom(foregroundColor: context.palette.textSecondary),
          child: const Text('Batal'),
        ),
        TextButton(
          onPressed: _busy ? null : _confirm,
          style: TextButton.styleFrom(foregroundColor: context.palette.expenseNegative),
          child: const Text('Hapus'),
        ),
      ],
    );
  }
}

/// Every read that could still be holding a row the wipe removed. The list providers cascade to
/// what watches them, so only the leaves are named: the summary, the breakdown, the balance and
/// the category counts all watch the transaction list, and invalidating it is what moves them.
void _invalidateReads(WidgetRef ref) {
  ref.invalidate(categoryListProvider);
  ref.invalidate(transactionListProvider);
  ref.invalidate(walletListProvider);
  ref.invalidate(userNameProvider);
  ref.invalidate(avatarColorProvider);
}
