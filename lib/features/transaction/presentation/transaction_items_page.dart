import 'package:caqu/core/utils/currency_format.dart';
import 'package:caqu/core/utils/thousand_separator_formatter.dart';
import 'package:caqu/design/app_palette.dart';
import 'package:caqu/design/app_spacing.dart';
import 'package:caqu/design/app_text_styles.dart';
import 'package:caqu/features/transaction/domain/transaction_item.dart';
import 'package:caqu/widgets/confirm_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The receipt line items on their own page, opened from a trigger row. Two modes:
///
/// - Edit, from the form after a scan. Rows edit a working copy; `Simpan` validates,
///   returns the valid rows, and the form writes the sum into its amount field.
///   Closing with unsaved edits asks first. Editing never touches `nominal` on its own.
/// - View, from the detail screen. Read-only rows plus the informational sum.
///
/// A page rather than an inline section: the rows pushed the form's save button out of
/// the viewport. See `DESIGN.md` §5.5 and §5.6.
class TransactionItemsPage extends StatefulWidget {
  const TransactionItemsPage.edit({required this.initialItems, this.discount, super.key})
    : readOnly = false;

  const TransactionItemsPage.view({required this.initialItems, super.key})
    : readOnly = true,
      discount = null;

  final bool readOnly;
  final List<TransactionItem> initialItems;
  final int? discount;

  @override
  State<TransactionItemsPage> createState() => _TransactionItemsPageState();
}

class _TransactionItemsPageState extends State<TransactionItemsPage> {
  late List<_RowState> _rows;
  late final List<_RowState> _initial;
  var _nextId = 0;

  @override
  void initState() {
    super.initState();
    _RowState seed(TransactionItem item) => _RowState(
      id: _nextId++,
      nama: item.nama,
      qty: item.qty.toString(),
      harga: formatRupiahDigits(item.harga),
      isFee: item.isFee,
    );
    _initial = [for (final item in widget.initialItems) seed(item)];
    _rows = [for (final item in widget.initialItems) seed(item)];
  }

  bool get _isDirty {
    if (_rows.length != _initial.length) return true;
    for (var i = 0; i < _rows.length; i++) {
      final current = _rows[i];
      final first = _initial[i];
      if (current.nama != first.nama ||
          current.qty != first.qty ||
          current.harga != first.harga ||
          current.isFee != first.isFee) {
        return true;
      }
    }
    return false;
  }

  String get _saveHint {
    if (widget.discount != null) {
      return 'Menyimpan juga menyesuaikan nominal form dengan rincian dan diskon.';
    }
    return 'Menyimpan juga menyesuaikan nominal form dengan jumlah rincian.';
  }

  List<TransactionItem>? _validOrNull() {
    final valid = <TransactionItem>[];
    for (final row in _rows) {
      if (row.nama.trim().isEmpty) continue;
      final parsed = TransactionItem.tryParse(row.nama, int.tryParse(row.qty), row.harga);
      if (parsed == null) return null;
      valid.add(
        TransactionItem(
          nama: parsed.nama,
          qty: parsed.qty,
          harga: parsed.harga,
          isFee: row.isFee,
        ),
      );
    }
    return valid;
  }

  Future<void> _save() async {
    final valid = _validOrNull();
    if (valid == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Periksa kembali rincian belanja')));
      return;
    }
    if (!mounted) return;
    Navigator.of(context).pop(valid);
  }

  /// A clean page closes silently. A dirty one asks first: `Batal` discards the edits and
  /// returns to the form, `Tetap disini` (and a tap outside) keeps the page open. Saving is
  /// the `Simpan` button alone, so the dialog never commits.
  Future<void> _maybeClose() async {
    if (widget.readOnly || !_isDirty) {
      if (mounted) Navigator.of(context).pop();
      return;
    }
    final stay = await showConfirmDialog(
      context: context,
      title: 'Perubahan belum disimpan?',
      body: 'Batal akan membuang perubahan rincian. Ketuk Tetap disini untuk kembali ke halaman.',
      confirmLabel: 'Tetap disini',
      destructiveColor: context.palette.focusBorder,
    );
    if (stay == false && mounted) {
      Navigator.of(context).pop();
    }
  }

  void _remove(int id) => setState(() => _rows.removeWhere((row) => row.id == id));

  void _addRow() => setState(() => _rows.add(_RowState(id: _nextId++, qty: '1')));

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: widget.readOnly || !_isDirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (!didPop) await _maybeClose();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Rincian Struk'),
            leading: IconButton(
              tooltip: 'Tutup',
              icon: const Icon(Icons.close),
              onPressed: _maybeClose,
            ),
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.screenPadding,
                AppSpacing.sm,
                AppSizes.screenPadding,
                AppSpacing.xl,
              ),
              children: [
                if (widget.readOnly)
                  for (final row in _rows) ...[
                    _ViewRow(row: row),
                    Divider(height: AppSpacing.md, color: context.palette.hairline),
                  ]
                else
                  for (final row in _rows)
                    _ItemRow(
                      key: ValueKey(row.id),
                      row: row,
                      onChanged: (_) => setState(() {}),
                      onDelete: () => _remove(row.id),
                    ),
                if (!widget.readOnly) ...[
                  const SizedBox(height: AppSpacing.sm),
                  _AddRowButton(onTap: _addRow),
                ],
                const SizedBox(height: AppSpacing.sm),
                _SumLine(rows: _rows),
                if (widget.discount != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  _Adjustment(rows: _rows, discount: widget.discount),
                ],
                if (!widget.readOnly) ...[
                  const SizedBox(height: AppSpacing.sm),
                  FilledButton(
                    onPressed: _save,
                    style: FilledButton.styleFrom(
                      backgroundColor: context.palette.focusBorder,
                      foregroundColor: context.palette.focusForeground,
                      minimumSize: const Size.fromHeight(AppSizes.minTouchTarget),
                      textStyle: AppTextStyles.titleMedium,
                    ),
                    child: const Text('Simpan'),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    _saveHint,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: context.palette.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RowState {
  _RowState({
    required this.id,
    this.nama = '',
    this.qty = '1',
    this.harga = '',
    this.isFee = false,
  });

  final int id;
  String nama;
  String qty;
  String harga;
  final bool isFee;
}

class _ViewRow extends StatelessWidget {
  const _ViewRow({required this.row});

  final _RowState row;

  @override
  Widget build(BuildContext context) {
    final item = TransactionItem.tryParse(row.nama, int.tryParse(row.qty), row.harga);
    if (item == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(
            child: Text(
              item.nama,
              style: AppTextStyles.bodyMedium.copyWith(
                color: context.palette.textPrimary,
              ),
            ),
          ),
          if (!row.isFee) ...[
            Text(
              '×${item.qty}',
              style: AppTextStyles.bodySmall.copyWith(
                color: context.palette.textSecondary,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
          ],
          Text(
            formatRupiah(item.lineTotal),
            style: AppTextStyles.bodyMedium.copyWith(color: context.palette.textPrimary),
          ),
        ],
      ),
    );
  }
}

class _ItemRow extends StatefulWidget {
  const _ItemRow({
    required this.row,
    required this.onChanged,
    required this.onDelete,
    super.key,
  });

  final _RowState row;
  final ValueChanged<_RowState> onChanged;
  final VoidCallback onDelete;

  @override
  State<_ItemRow> createState() => _ItemRowState();
}

class _ItemRowState extends State<_ItemRow> {
  late final TextEditingController _nama;
  late final TextEditingController _qty;
  late final TextEditingController _harga;

  @override
  void initState() {
    super.initState();
    _nama = TextEditingController(text: widget.row.nama);
    _qty = TextEditingController(text: widget.row.qty);
    _harga = TextEditingController(text: widget.row.harga);
  }

  @override
  void dispose() {
    _nama.dispose();
    _qty.dispose();
    _harga.dispose();
    super.dispose();
  }

  void _update() {
    widget.row.nama = _nama.text;
    widget.row.qty = _qty.text;
    widget.row.harga = _harga.text;
    widget.onChanged(widget.row);
  }

  @override
  Widget build(BuildContext context) {
    final isFee = widget.row.isFee;
    final hargaField = TextFormField(
      controller: _harga,
      keyboardType: TextInputType.number,
      inputFormatters: [thousandSeparatorFormatter],
      decoration: InputDecoration(labelText: isFee ? 'Harga' : 'Harga satuan'),
      onChanged: (_) => _update(),
    );
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _nama,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(labelText: isFee ? 'Keterangan' : 'Barang'),
                onChanged: (_) => _update(),
              ),
            ),
            IconButton(
              tooltip: 'Hapus baris',
              icon: const Icon(Icons.delete_outline),
              color: context.palette.expenseNegative,
              onPressed: widget.onDelete,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        if (isFee)
          hargaField
        else
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _qty,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(labelText: 'Jumlah'),
                  onChanged: (_) => _update(),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(flex: 2, child: hargaField),
            ],
          ),
        const SizedBox(height: AppSpacing.xs),
        _RowTotal(nama: _nama.text, qty: _qty.text, harga: _harga.text),
        Divider(height: AppSpacing.lg, color: context.palette.hairline),
      ],
    );
  }
}

/// The row's own total, display only: quantity times unit price, following every keystroke
/// through the parent's rebuild. A dash when the row cannot parse yet — zero would read
/// as a priced row rather than an unfinished one.
class _RowTotal extends StatelessWidget {
  const _RowTotal({required this.nama, required this.qty, required this.harga});

  final String nama;
  final String qty;
  final String harga;

  @override
  Widget build(BuildContext context) {
    final item = TransactionItem.tryParse(nama, int.tryParse(qty), harga);
    return Align(
      alignment: Alignment.centerRight,
      child: Text(
        item == null ? 'Total —' : 'Total ${formatRupiah(item.lineTotal)}',
        style: AppTextStyles.bodySmall.copyWith(color: context.palette.textSecondary),
      ),
    );
  }
}

int _sumRows(List<_RowState> rows) {
  var sum = 0;
  for (final row in rows) {
    if (row.nama.trim().isEmpty) continue;
    final item = TransactionItem.tryParse(row.nama, int.tryParse(row.qty), row.harga);
    if (item == null) continue;
    sum += item.lineTotal;
  }
  return sum;
}

class _SumLine extends StatelessWidget {
  const _SumLine({required this.rows});

  final List<_RowState> rows;

  @override
  Widget build(BuildContext context) {
    return Text(
      'Jumlah rincian ${formatRupiah(_sumRows(rows))}',
      style: AppTextStyles.bodySmall.copyWith(color: context.palette.textSecondary),
    );
  }
}

/// The receipt's non-item part. Only a discount is left: a scanned tax became an
/// editable fee row above, so the sum already includes it. Only the form has the
/// discount; the detail screen stores no breakdown.
class _Adjustment extends StatelessWidget {
  const _Adjustment({required this.rows, this.discount});

  final List<_RowState> rows;
  final int? discount;

  @override
  Widget build(BuildContext context) {
    final paid = _sumRows(rows) - (discount ?? 0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (discount case final value?)
          _AdjustmentRow(label: 'Diskon', value: '\u2212${formatRupiah(value)}'),
        _AdjustmentRow(label: 'Total', value: formatRupiah(paid), emphasis: true),
      ],
    );
  }
}

class _AddRowButton extends StatelessWidget {
  const _AddRowButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: onTap,
        icon: const Icon(Icons.add, size: 20),
        label: const Text('Tambah Lainnya'),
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

class _AdjustmentRow extends StatelessWidget {
  const _AdjustmentRow({required this.label, required this.value, this.emphasis = false});

  final String label;
  final String value;
  final bool emphasis;

  @override
  Widget build(BuildContext context) {
    final style = emphasis
        ? AppTextStyles.bodyMedium.copyWith(color: context.palette.textPrimary)
        : AppTextStyles.bodySmall.copyWith(color: context.palette.textSecondary);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Text(value, style: style),
        ],
      ),
    );
  }
}
