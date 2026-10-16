import 'package:caqu/core/utils/currency_format.dart';
import 'package:caqu/core/utils/date_format.dart';
import 'package:caqu/core/utils/thousand_separator_formatter.dart';
import 'package:caqu/design/app_palette.dart';
import 'package:caqu/design/app_spacing.dart';
import 'package:caqu/design/app_text_styles.dart';
import 'package:caqu/design/category_style.dart';
import 'package:caqu/features/category/domain/category.dart';
import 'package:caqu/features/category/presentation/category_providers.dart';
import 'package:caqu/features/receipt/domain/image_format.dart';
import 'package:caqu/features/receipt/domain/scan_failure.dart';
import 'package:caqu/features/receipt/domain/scanned_receipt.dart';
import 'package:caqu/features/receipt/presentation/receipt_providers.dart';
import 'package:caqu/features/receipt/presentation/scan_consent_dialog.dart';
import 'package:caqu/features/receipt/presentation/scan_source_sheet.dart';
import 'package:caqu/features/transaction/domain/transaction.dart';
import 'package:caqu/features/transaction/domain/transaction_draft.dart';
import 'package:caqu/features/transaction/domain/transaction_item.dart';
import 'package:caqu/features/transaction/presentation/transaction_items_page.dart';
import 'package:caqu/features/transaction/presentation/transaction_providers.dart';
import 'package:caqu/features/wallet/domain/wallet.dart';
import 'package:caqu/features/wallet/presentation/wallet_name_dialog.dart';
import 'package:caqu/features/wallet/presentation/wallet_providers.dart';
import 'package:caqu/widgets/loading_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Mode C, and the only place money is entered. A [transaction] argument means edit: every field
/// pre-fills and the type control locks. No argument means create. One screen, because two
/// copies of these fields would drift.
class TransactionFormScreen extends ConsumerStatefulWidget {
  const TransactionFormScreen({this.presetType, this.transaction, super.key});

  final TransactionType? presetType;
  final Transaction? transaction;

  @override
  ConsumerState<TransactionFormScreen> createState() => _TransactionFormScreenState();
}

class _TransactionFormScreenState extends ConsumerState<TransactionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amount;
  late final TextEditingController _judul;
  late final TextEditingController _catatan;
  late final FocusNode _amountFocus;

  late TransactionType _tipe;
  int? _kategoriId;
  int? _dompetId;
  late DateTime _tanggal;
  bool _saving = false;
  bool _scanning = false;

  /// Scan result rows, as the user edits them. Create mode and expense only, like the scan
  /// itself; empty means no scan has seeded this form yet.
  List<TransactionItem> _scanItems = const [];

  /// The scan's own adjustment beside the rows: `total` includes it, the rows do not.
  int? _scanDiscount;

  /// Both rules are checked on submit rather than on change, so the form does not shout at
  /// someone who has not finished typing.
  bool _submitted = false;

  bool get _isEditing => widget.transaction != null;

  /// A category says what the money was for. Income has no such thing, so it has no field —
  /// and no income row written from here carries a `kategori_id`. See `PRD.md` US-6.
  bool get _wantsKategori => !_tipe.isIncome;

  @override
  void initState() {
    super.initState();
    final existing = widget.transaction;
    final preset = widget.presetType;
    _tipe =
        existing?.tipe ??
        (preset == null || preset == TransactionType.unknown
            ? TransactionType.expense
            : preset);
    _kategoriId = existing?.kategoriId;
    _dompetId = existing?.dompetId;
    _tanggal = existing == null
        ? dayStart(DateTime.now())
        : dayStart(DateTime.fromMillisecondsSinceEpoch(existing.tanggal));
    _amount = TextEditingController(
      text: existing == null ? '' : formatRupiahDigits(existing.nominal),
    );
    _judul = TextEditingController(text: existing?.judul ?? '');
    _catatan = TextEditingController(text: existing?.catatan ?? '');
    _amountFocus = FocusNode();
  }

  @override
  void dispose() {
    _amount.dispose();
    _judul.dispose();
    _catatan.dispose();
    _amountFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _isEditing ? _edit(context) : _create(context);
  }

  Widget _create(BuildContext context) => _body(context, 'Tambah Transaksi');

  Widget _edit(BuildContext context) => _body(context, 'Edit Transaksi');

  Widget _body(BuildContext context, String title) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        appBar: AppBar(
          title: Text(title),
          leading: IconButton(
            tooltip: 'Tutup',
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.screenPadding,
                AppSpacing.sm,
                AppSizes.screenPadding,
                AppSpacing.xl,
              ),
              children: [
                _amountField(),
                const SizedBox(height: AppSpacing.xl),
                _typeControl(),
                const SizedBox(height: AppSpacing.lg),
                if (!_isEditing && _wantsKategori) ...[
                  _scanAction(),
                  const SizedBox(height: AppSpacing.lg),
                ],
                _judulField(),
                const SizedBox(height: AppSpacing.lg),
                if (_wantsKategori) ...[
                  _categoryRow(),
                  const SizedBox(height: AppSpacing.lg),
                ],
                _walletRow(),
                const SizedBox(height: AppSpacing.lg),
                _dateRow(),
                const SizedBox(height: AppSpacing.lg),
                _catatanField(),
                const SizedBox(height: AppSpacing.xl),
                if (!_isEditing && _scanItems.isNotEmpty) ...[
                  _itemsRow(),
                  const SizedBox(height: AppSpacing.xl),
                ],
                _saveButton(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The biggest thing on the screen because it is the field the user came here to fill. Tapping
  /// it focuses and raises the numeric keyboard.
  Widget _amountField() {
    final palette = context.palette;
    return Column(
      children: [
        TextFormField(
          controller: _amount,
          focusNode: _amountFocus,
          autofocus: !_isEditing,
          textAlign: TextAlign.center,
          keyboardType: const TextInputType.numberWithOptions(decimal: false),
          inputFormatters: [thousandSeparatorFormatter],
          style: AppTextStyles.amountLarge.copyWith(
            color: _tipe.isIncome ? palette.incomePositive : palette.expenseNegative,
          ),
          decoration: InputDecoration(
            hintText: '0',
            hintStyle: AppTextStyles.amountLarge.copyWith(color: palette.textSecondary),
            prefixText: 'Rp ',
            prefixStyle: AppTextStyles.amountLarge.copyWith(color: palette.textSecondary),
          ),
          validator: (value) => (value ?? '').isEmpty || parseNominal(value!) == null
              ? 'Nominal harus lebih dari 0'
              : null,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          _tipe.isIncome ? 'Pemasukan' : 'Pengeluaran',
          style: AppTextStyles.caption.copyWith(
            color: _tipe.isIncome ? palette.incomePositive : palette.expenseNegative,
          ),
        ),
      ],
    );
  }

  Widget _typeControl() {
    // Equal halves. Sized to their content the two labels need 381 dp and the row has 353 dp,
    // which overflows by 32 dp on the narrowest phone this ships on, so the split is fixed by
    // the available width instead of by the words.
    return Row(
      children: [
        for (final type in const [TransactionType.expense, TransactionType.income]) ...[
          if (type == TransactionType.income) const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _TypeSegment(
              type: type,
              selected: _tipe == type,
              // Changing the direction of a stored row is a different operation from editing it.
              enabled: !_isEditing,
              onTap: () => setState(() {
                _tipe = type;
                _amountFocus.requestFocus();
              }),
            ),
          ),
        ],
      ],
    );
  }

  Widget _scanAction() {
    if (_scanning) {
      return const _ScanProgress();
    }
    final available = ref.watch(scanAvailableProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          onPressed: available ? _startScan : null,
          icon: const Icon(Icons.document_scanner_outlined),
          label: const Text('Scan Struk'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(AppSizes.minTouchTarget),
            textStyle: AppTextStyles.titleMedium,
          ),
        ),
        if (!available)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Text(
              'Butuh koneksi internet',
              style: AppTextStyles.bodySmall.copyWith(
                color: context.palette.textSecondary,
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _startScan() async {
    final settings = ref.read(scanSettingsRepositoryProvider);
    if (!await settings.hasConsented()) {
      if (!mounted) {
        return;
      }
      final accepted = await showScanConsentDialog(context);
      if (accepted != true) {
        return;
      }
      await settings.setConsented();
      if (!mounted) {
        return;
      }
    }
    if (!mounted) {
      return;
    }
    final picked = await showScanSourceSheet(
      context,
      imagePicker: ref.read(scanImagePickerProvider),
    );
    if (picked == null) {
      return;
    }
    final bytes = await picked.readAsBytes();
    if (!mounted) {
      return;
    }
    final mimeType = detectImageMimeType(bytes);
    if (mimeType == null) {
      _showScanMessage('Format foto tidak didukung. Pilih foto JPEG, PNG, atau WebP.');
      return;
    }
    setState(() => _scanning = true);
    final result = await ref
        .read(scanControllerProvider.notifier)
        .scan(bytes: bytes, mimeType: mimeType);
    if (!mounted) {
      return;
    }
    setState(() => _scanning = false);
    if (result.hasError) {
      _showScanMessage(_scanFailureMessage(result.error));
      return;
    }
    final receipt = result.value;
    if (receipt == null) {
      _showScanMessage(_scanFailureMessage(result.error));
      return;
    }
    _applyScanResult(receipt);
  }

  void _applyScanResult(ScannedReceipt receipt) {
    final merchant = receipt.merchant;
    if (_judul.text.isEmpty && merchant != null && merchant.isNotEmpty) {
      _judul.text = merchant;
    }
    final total = receipt.total;
    if (_amount.text.isEmpty && total != null) {
      _amount.text = formatRupiahDigits(total);
    }
    final suggestion = receipt.categorySuggestion;
    if (_kategoriId == null && suggestion != null) {
      final categories = ref.read(categoryListProvider).value;
      if (categories != null) {
        final wanted = suggestion.trim().toLowerCase();
        for (final category in categories) {
          if (category.nama.trim().toLowerCase() == wanted) {
            _kategoriId = category.id;
            break;
          }
        }
      }
    }
    final date = receipt.date;
    if (date != null) {
      _tanggal = dayStart(date);
    }
    // Like every other field the scan fills: only when the form holds nothing yet, so a
    // second scan never discards the user's row edits.
    if (_scanItems.isEmpty) {
      // The rows already reaching the total means the printed prices are tax-inclusive
      // (a single "Total" line), so a fee row would double-count the tax. Only a receipt
      // that prints a pre-tax subtotal below the total has a tax to add.
      final goodsSum = TransactionItem.sum(receipt.items);
      final taxIncluded =
          receipt.items.isNotEmpty && receipt.total != null && goodsSum == receipt.total;
      final rows = [
        ...receipt.items,
        if (receipt.tax != null && !taxIncluded)
          TransactionItem(nama: 'Pajak', qty: 1, harga: receipt.tax!, isFee: true),
      ];
      if (rows.isNotEmpty) {
        _scanItems = rows;
        _scanDiscount = receipt.discount;
      }
    }
    final partial =
        receipt.merchant == null ||
        receipt.date == null ||
        receipt.total == null ||
        receipt.categorySuggestion == null;
    setState(() {});
    _showScanMessage(
      partial
          ? 'Sebagian data tidak terbaca. Lengkapi sendiri.'
          : 'Periksa hasil scan sebelum menyimpan.',
    );
  }

  void _showScanMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  String _scanFailureMessage(Object? error) {
    return switch (error) {
      ScanOffline() => 'Butuh koneksi internet untuk scan struk.',
      ScanTimeout() => 'Pemrosesan terlalu lama. Coba lagi atau isi manual.',
      ScanNotAReceipt() =>
        'Foto tidak terbaca sebagai struk. Coba foto yang lebih jelas.',
      ScanRateLimited() => 'Batas scan tercapai. Coba lagi nanti atau isi manual.',
      ScanImageTooLarge() => 'Foto terlalu besar. Pilih foto lain.',
      ScanUnsupportedFormat() =>
        'Format foto tidak didukung. Pilih foto JPEG, PNG, atau WebP.',
      _ => 'Gagal memproses struk. Isi manual atau coba lagi.',
    };
  }

  /// One row that opens the items page. An inline section pushed the save button out of
  /// the viewport; a trigger row keeps the form its old height. See `DESIGN.md` §5.6.
  Widget _itemsRow() {
    final count = _scanItems.length;
    final sum = formatRupiah(TransactionItem.sum(_scanItems));
    return _FieldRow(
      label: 'Rincian Struk',
      value: '$count baris • $sum',
      onTap: _openItemsPage,
    );
  }

  /// The items page returns the validated rows, or null when the user left without
  /// saving. A zero sum never touches the amount: it would blank a nominal the scan
  /// read correctly. The scan's discount rides along, so editing rows keeps the amount
  /// paid rather than dropping the non-item part of the receipt.
  Future<void> _openItemsPage() async {
    final saved = await Navigator.of(context).push<List<TransactionItem>>(
      MaterialPageRoute(
        builder: (_) =>
            TransactionItemsPage.edit(initialItems: _scanItems, discount: _scanDiscount),
      ),
    );
    if (saved == null || !mounted) return;
    setState(() {
      _scanItems = saved;
      final sum = TransactionItem.sum(saved);
      if (sum > 0) {
        final paid = sum - (_scanDiscount ?? 0);
        if (paid > 0) _amount.text = formatRupiahDigits(paid);
      }
    });
  }

  Widget _judulField() {
    return TextFormField(
      controller: _judul,
      textCapitalization: TextCapitalization.sentences,
      textInputAction: TextInputAction.next,
      decoration: const InputDecoration(labelText: 'Judul'),
      validator: (value) => (value ?? '').trim().isEmpty ? 'Judul wajib diisi' : null,
    );
  }

  Widget _categoryRow() {
    final palette = context.palette;
    return ref
        .watch(categoryListProvider)
        .when(
          loading: () => _FieldRow(
            label: 'Kategori',
            value: 'Memuat kategori...',
            valueColor: palette.textSecondary,
            onTap: null,
            busy: true,
          ),
          error: (error, stack) => _FieldRow(
            label: 'Kategori',
            value: 'Gagal dimuat, ketuk untuk coba lagi',
            valueColor: palette.expenseNegative,
            onTap: () => ref.invalidate(categoryListProvider),
          ),
          data: (categories) {
            final selected = _selectedCategory(categories);
            return _FieldRow(
              label: 'Kategori',
              value: selected?.nama ?? 'Pilih kategori',
              valueColor: selected == null ? palette.textSecondary : palette.textPrimary,
              error: _submitted && selected == null ? 'Kategori wajib diisi' : null,
              onTap: () => _pickCategory(categories),
            );
          },
        );
  }

  /// Required for both types: a rupiah that moves has to move somewhere. With no wallet in the
  /// database the row becomes a create affordance rather than a picker over nothing, so the form
  /// is never a dead end — the only way out of it is a wallet.
  Widget _walletRow() {
    final palette = context.palette;
    return ref
        .watch(walletListProvider)
        .when(
          loading: () => _FieldRow(
            label: 'Dompet',
            value: 'Memuat dompet...',
            valueColor: palette.textSecondary,
            onTap: null,
            busy: true,
          ),
          error: (error, stack) => _FieldRow(
            label: 'Dompet',
            value: 'Gagal dimuat, ketuk untuk coba lagi',
            valueColor: palette.expenseNegative,
            onTap: () => ref.invalidate(walletListProvider),
          ),
          data: (wallets) {
            final selected = _selectedWallet(wallets);
            if (wallets.isEmpty) {
              return _FieldRow(
                label: 'Dompet',
                value: 'Buat dompet dulu',
                valueColor: palette.focusBorder,
                onTap: () => _createWallet(),
              );
            }
            final insufficient =
                selected != null &&
                !_walletAffordable(selected, parseNominal(_amount.text));
            return _FieldRow(
              label: 'Dompet',
              value: selected?.nama ?? 'Pilih dompet',
              valueColor: selected == null ? palette.textSecondary : palette.textPrimary,
              error: _submitted
                  ? (insufficient
                        ? 'Saldo dompet tidak cukup'
                        : (selected == null ? 'Dompet wajib dipilih' : null))
                  : null,
              onTap: () => _pickWallet(wallets),
            );
          },
        );
  }

  Widget _dateRow() {
    return _FieldRow(
      label: 'Tanggal',
      value: formatTanggalPendek(_tanggal),
      onTap: _pickDate,
    );
  }

  Widget _catatanField() {
    return TextFormField(
      controller: _catatan,
      maxLines: 3,
      minLines: 3,
      textCapitalization: TextCapitalization.sentences,
      decoration: const InputDecoration(labelText: 'Catatan', alignLabelWithHint: true),
    );
  }

  Widget _saveButton() {
    return FilledButton(
      onPressed: (_saving || _scanning) ? null : _save,
      style: FilledButton.styleFrom(
        backgroundColor: context.palette.focusBorder,
        foregroundColor: context.palette.focusForeground,
        minimumSize: const Size.fromHeight(AppSizes.minTouchTarget + 4),
        textStyle: AppTextStyles.titleMedium,
      ),
      child: _saving
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Text('Simpan'),
    );
  }

  Category? _selectedCategory(List<Category>? categories) {
    if (_kategoriId == null || categories == null) return null;
    for (final category in categories) {
      if (category.id == _kategoriId) return category;
    }
    return null;
  }

  Wallet? _selectedWallet(List<Wallet> wallets) {
    final id = _dompetId;
    if (id == null) return null;
    for (final wallet in wallets) {
      if (wallet.id == id) return wallet;
    }
    return null;
  }

  /// The rupiah a wallet can still hold for this expense. When editing, the stored row's own
  /// amount is added back: the wallet's balance already has it subtracted, so without the
  /// correction editing a row would report its own wallet as too poor to keep it.
  int _walletAvailable(Wallet wallet) {
    final existing = widget.transaction;
    if (existing != null && !existing.tipe.isIncome && existing.dompetId == wallet.id) {
      return wallet.saldo + existing.nominal;
    }
    return wallet.saldo;
  }

  /// Income adds to a wallet, so no wallet is ever out of reach there. An unparseable amount
  /// leaves every wallet selectable; the amount field's own validator is what refuses it.
  bool _walletAffordable(Wallet wallet, int? amount) {
    if (_tipe.isIncome || amount == null) return true;
    return _walletAvailable(wallet) >= amount;
  }

  Future<void> _pickCategory(List<Category> categories) async {
    final chosen = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      builder: (context) =>
          _CategoryPickerSheet(categories: categories, selectedId: _kategoriId),
    );
    if (!mounted || chosen == null) return;
    setState(() => _kategoriId = chosen);
  }

  Future<void> _pickWallet(List<Wallet> wallets) async {
    final amount = parseNominal(_amount.text);
    final disabledIds = {
      for (final wallet in wallets)
        if (!_walletAffordable(wallet, amount)) wallet.id,
    };
    final chosen = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _WalletPickerSheet(
        wallets: wallets,
        selectedId: _dompetId,
        disabledIds: disabledIds,
      ),
    );
    if (!mounted || chosen == null) return;
    setState(() => _dompetId = chosen);
  }

  /// The same dialog the Dompet screen adds a wallet with, so a wallet created here is a first
  /// class row there and not a second kind of thing.
  Future<void> _createWallet() async {
    final nama = await showWalletNameDialog(context);
    if (nama == null) return;
    final id = await ref.read(walletRepositoryProvider).insert(nama);
    ref.invalidate(walletListProvider);
    if (!mounted) return;
    setState(() => _dompetId = id);
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _tanggal,
      firstDate: DateTime(now.year - 5),
      // The invalid date is then unreachable by picking; the validator still exists for a
      // restored or programmatically set state.
      lastDate: dayStart(now),
      builder: (context, child) =>
          Theme(data: AppThemeOverrides.forPicker(context), child: child!),
    );
    if (picked != null) setState(() => _tanggal = dayStart(picked));
  }

  Future<void> _save() async {
    if (_scanning) {
      return;
    }
    setState(() => _submitted = true);
    // Fail closed. An unresolved or failed wallet list leaves the wallet unaffordable, so the
    // worst case here is a blocked save rather than a row written into no wallet — or into a
    // wallet the expense would drive negative.
    final wallets = ref.read(walletListProvider).value;
    final selected = wallets == null ? null : _selectedWallet(wallets);
    final affordable =
        selected != null && _walletAffordable(selected, parseNominal(_amount.text));
    final valid =
        _dompetId != null && (!_wantsKategori || _kategoriId != null) && affordable;
    if (!(_formKey.currentState?.validate() ?? false) || !valid) return;
    setState(() => _saving = true);

    final existing = widget.transaction;
    final draft =
        TransactionDraft(
          judul: _judul.text,
          nominal: _amount.text,
          tipe: _tipe,
          // Null rather than `_kategoriId` for income: the type control is locked while editing,
          // so an income row can never have picked one, and writing the field's stale value would
          // attach a category to money that has no category.
          kategoriId: _wantsKategori ? _kategoriId : null,
          dompetId: _dompetId,
          tanggal: _tanggal,
          catatan: _catatan.text,
        ).toTransaction(
          id: existing?.id ?? 0,
          createdAt: existing?.createdAt ?? DateTime.now().millisecondsSinceEpoch,
        );

    final failure = await AsyncValue.guard(() async {
      final repo = ref.read(transactionRepositoryProvider);
      if (existing == null) {
        await repo.insertWithItems(draft, _scanItems);
      } else {
        await repo.update(draft);
      }
    });

    if (!mounted) return;
    setState(() => _saving = false);
    if (failure.hasError) {
      // The form stays populated: a failed save that clears the fields destroys the user's typing.
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Gagal menyimpan transaksi')));
      return;
    }
    ref.invalidate(transactionListProvider);
    ref.invalidate(categoryListProvider);
    Navigator.of(context).pop();
  }
}

/// Material's date picker defaults to its own colours, which are neither token. This keeps the
/// picker on the sheet instead of dropping an untokened M3 surface into a Mode C screen.
abstract final class AppThemeOverrides {
  static ThemeData forPicker(BuildContext context) {
    final base = Theme.of(context);
    return base.copyWith(
      colorScheme: base.colorScheme.copyWith(
        surface: context.palette.sheetElevated,
        onSurface: context.palette.textPrimary,
        primary: context.palette.focusBorder,
        onPrimary: context.palette.focusForeground,
      ),
    );
  }
}

class _ScanProgress extends StatelessWidget {
  const _ScanProgress();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const LoadingState(label: 'Membaca struk...'),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Membaca struk...',
          style: AppTextStyles.bodyMedium.copyWith(color: context.palette.textPrimary),
        ),
      ],
    );
  }
}

class _TypeSegment extends StatelessWidget {
  const _TypeSegment({
    required this.type,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final TransactionType type;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isIncome = type.isIncome;
    final foreground = !enabled
        ? palette.navInactive
        : selected
        ? palette.focusForeground
        : palette.textSecondary;
    final accent = !enabled
        ? palette.navInactive
        : selected
        ? palette.focusForeground
        : (isIncome ? palette.incomePositive : palette.expenseNegative);
    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        onTap: enabled ? onTap : null,
        child: Container(
          alignment: Alignment.center,
          constraints: const BoxConstraints(minHeight: AppSizes.minTouchTarget),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: selected ? palette.focusBorder : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(
              color: selected ? palette.focusBorder : palette.inputBorder,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isIncome ? Icons.arrow_downward : Icons.arrow_upward,
                size: 16,
                color: accent,
              ),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text(
                  isIncome ? 'Pemasukan' : 'Pengeluaran',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall.copyWith(color: foreground),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FieldRow extends StatelessWidget {
  const _FieldRow({
    required this.label,
    required this.value,
    required this.onTap,
    this.valueColor,
    this.busy = false,
    this.error,
  });

  final String label;
  final String value;
  final VoidCallback? onTap;
  final Color? valueColor;

  /// Swaps the chevron for a spinner. A chevron on a row that cannot be tapped promises
  /// something the field is not currently able to do.
  final bool busy;

  /// Rendered in the decorator's own error slot, so the row's height is the same whether or not
  /// there is a message. A row that grows when it complains pushes whatever is below it.
  final String? error;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: InputDecorator(
        decoration: InputDecoration(labelText: label, errorText: error),
        child: Row(
          children: [
            Expanded(
              child: Text(
                value,
                style: AppTextStyles.bodyLarge.copyWith(
                  color: valueColor ?? context.palette.textPrimary,
                ),
              ),
            ),
            if (busy)
              SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: context.palette.textSecondary,
                ),
              )
            else
              Icon(Icons.chevron_right, size: 20, color: context.palette.textSecondary),
          ],
        ),
      ),
    );
  }
}

/// Tinted icons per DESIGN.md 3.1. There is no "no category" row: an expense has to say what it
/// was for, and a null there now only ever comes from a deleted category (`DESIGN.md` §4).
class _CategoryPickerSheet extends StatelessWidget {
  const _CategoryPickerSheet({required this.categories, required this.selectedId});

  final List<Category> categories;
  final int? selectedId;

  @override
  Widget build(BuildContext context) {
    return _PickerSheet(
      title: 'Kategori',
      emptyBody: 'Belum ada kategori. Buat dulu di tab Kategori.',
      children: [
        for (final category in categories)
          _PickerRow(
            label: category.nama,
            selected: category.id == selectedId,
            onTap: () => Navigator.of(context).pop(category.id),
            leading: Builder(
              builder: (context) {
                final style = CategoryStyle(
                  color: Color(category.colorValue),
                  icon: iconForCode(category.iconCode),
                );
                return Container(
                  width: AppSizes.categoryIconTile,
                  height: AppSizes.categoryIconTile,
                  decoration: BoxDecoration(
                    color: style.tiledBackground(context),
                    borderRadius: BorderRadius.circular(AppRadius.card / 2),
                  ),
                  child: Icon(style.icon, color: style.ink(context), size: 20),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _WalletPickerSheet extends StatelessWidget {
  const _WalletPickerSheet({
    required this.wallets,
    required this.selectedId,
    required this.disabledIds,
  });

  final List<Wallet> wallets;
  final int? selectedId;

  /// The wallets an expense of the entered amount would drive negative. They stay listed so the
  /// balance column reads as a reason, not a disappearance.
  final Set<int> disabledIds;

  @override
  Widget build(BuildContext context) {
    final allDisabled = wallets.isNotEmpty && disabledIds.length == wallets.length;
    return _PickerSheet(
      title: 'Dompet',
      emptyBody: 'Belum ada dompet. Buat dulu di menu Dompet.',
      children: [
        if (allDisabled)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSizes.screenPadding,
              0,
              AppSizes.screenPadding,
              AppSpacing.md,
            ),
            child: Text(
              'Tidak ada dompet dengan saldo cukup.',
              style: AppTextStyles.bodySmall.copyWith(
                color: context.palette.expenseNegative,
              ),
            ),
          ),
        for (final wallet in wallets)
          _PickerRow(
            label: wallet.nama,
            subtitle: formatRupiahBalance(wallet.saldo),
            selected: wallet.id == selectedId,
            onTap: disabledIds.contains(wallet.id)
                ? null
                : () => Navigator.of(context).pop(wallet.id),
            leading: Icon(
              Icons.account_balance_wallet_outlined,
              color: context.palette.textSecondary,
            ),
          ),
      ],
    );
  }
}

/// The shape both pickers share: a title, an optional empty message, and a list of choices. Two
/// copies of a bottom sheet would drift in padding before they drifted in anything else.
class _PickerSheet extends StatelessWidget {
  const _PickerSheet({required this.title, required this.children, this.emptyBody});

  final String title;
  final String? emptyBody;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSizes.screenPadding,
              AppSpacing.sm,
              AppSizes.screenPadding,
              AppSpacing.md,
            ),
            child: Text(
              title,
              style: AppTextStyles.titleLarge.copyWith(
                color: context.palette.textPrimary,
              ),
            ),
          ),
          if (emptyBody != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.screenPadding,
                0,
                AppSizes.screenPadding,
                AppSpacing.md,
              ),
              child: Text(
                emptyBody!,
                style: AppTextStyles.bodySmall.copyWith(
                  color: context.palette.textSecondary,
                ),
              ),
            ),
          ...children,
        ],
      ),
    );
  }
}

class _PickerRow extends StatelessWidget {
  const _PickerRow({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.leading,
    this.subtitle,
  });

  final String label;
  final bool selected;

  /// Null is the disabled state: the row reads but does not respond, and `ListTile.enabled`
  /// reports it to an accessibility service rather than leaving a silently dead tap target.
  final VoidCallback? onTap;
  final Widget leading;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final palette = context.palette;
    final foreground = enabled ? palette.textPrimary : palette.navInactive;
    return ListTile(
      enabled: enabled,
      onTap: onTap,
      selected: selected,
      leading: leading,
      title: Text(label, style: AppTextStyles.bodyLarge.copyWith(color: foreground)),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle!,
              style: AppTextStyles.bodySmall.copyWith(
                color: enabled ? palette.textSecondary : palette.navInactive,
              ),
            ),
      trailing: selected ? Icon(Icons.check, color: palette.focusBorder, size: 20) : null,
    );
  }
}
