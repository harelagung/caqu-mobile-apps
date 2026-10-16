import 'package:caqu/design/app_palette.dart';
import 'package:caqu/design/app_spacing.dart';
import 'package:caqu/design/app_text_styles.dart';
import 'package:flutter/material.dart';

/// Asks for a wallet name and returns it trimmed, or null if the user backed out. Shared by the
/// Dompet screen's add and edit, and by the transaction form's own create — a wallet created from
/// the form is the same row as one created from Dompet, and two dialogs for it would be two
/// places to fix the wording.
Future<String?> showWalletNameDialog(BuildContext context, {String? initialName}) =>
    showDialog<String>(
      context: context,
      builder: (context) => _WalletNameDialog(initialName: initialName),
    );

class _WalletNameDialog extends StatefulWidget {
  const _WalletNameDialog({this.initialName});

  final String? initialName;

  @override
  State<_WalletNameDialog> createState() => _WalletNameDialogState();
}

class _WalletNameDialogState extends State<_WalletNameDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nama;

  bool get _isEditing => widget.initialName != null;

  @override
  void initState() {
    super.initState();
    _nama = TextEditingController(text: widget.initialName ?? '');
  }

  @override
  void dispose() {
    _nama.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      Navigator.of(context).pop(_nama.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        _isEditing ? 'Ubah Nama Dompet' : 'Tambah Dompet',
        style: AppTextStyles.titleMedium.copyWith(color: context.palette.textPrimary),
      ),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _nama,
          autofocus: true,
          maxLines: 1,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (_) => _submit(),
          decoration: const InputDecoration(
            labelText: 'Nama dompet',
            hintText: 'Contoh: Dana darurat',
          ),
          // Whitespace is not a name. Length is not capped: the column has no length limit, and a
          // limit invented here would reject something the database would have stored.
          validator: (value) =>
              (value ?? '').trim().isEmpty ? 'Nama dompet wajib diisi' : null,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          style: TextButton.styleFrom(foregroundColor: context.palette.textSecondary),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _submit,
          style: FilledButton.styleFrom(
            backgroundColor: context.palette.focusBorder,
            foregroundColor: context.palette.focusForeground,
            minimumSize: const Size(0, AppSizes.minTouchTarget),
          ),
          child: Text(_isEditing ? 'Simpan' : 'Tambah'),
        ),
      ],
    );
  }
}
