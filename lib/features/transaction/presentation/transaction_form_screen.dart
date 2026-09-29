import 'package:caqu/core/utils/currency_format.dart';
import 'package:caqu/core/utils/date_format.dart';
import 'package:caqu/core/utils/thousand_separator_formatter.dart';
import 'package:caqu/design/app_colors.dart';
import 'package:caqu/design/app_spacing.dart';
import 'package:caqu/design/app_text_styles.dart';
import 'package:caqu/design/category_style.dart';
import 'package:caqu/features/category/domain/category.dart';
import 'package:caqu/features/category/presentation/category_providers.dart';
import 'package:caqu/features/transaction/domain/transaction.dart';
import 'package:caqu/features/transaction/domain/transaction_draft.dart';
import 'package:caqu/features/transaction/presentation/transaction_providers.dart';
import 'package:flutter/material.dart';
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
  late DateTime _tanggal;
  bool _saving = false;

  bool get _isEditing => widget.transaction != null;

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
    return Scaffold(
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
              _judulField(),
              const SizedBox(height: AppSpacing.lg),
              _categoryRow(),
              const SizedBox(height: AppSpacing.lg),
              _dateRow(),
              const SizedBox(height: AppSpacing.lg),
              _catatanField(),
              const SizedBox(height: AppSpacing.xl),
              _saveButton(),
            ],
          ),
        ),
      ),
    );
  }

  /// The biggest thing on the screen because it is the field the user came here to fill. Tapping
  /// it focuses and raises the numeric keyboard.
  Widget _amountField() {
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
            color: _tipe.isIncome ? AppColors.incomePositive : AppColors.expenseNegative,
          ),
          decoration: InputDecoration(
            hintText: '0',
            hintStyle: AppTextStyles.amountLarge.copyWith(
              color: AppColors.textOnDarkSecondary,
            ),
            prefixText: 'Rp ',
            prefixStyle: AppTextStyles.amountLarge.copyWith(
              color: AppColors.textOnDarkSecondary,
            ),
          ),
          validator: (value) => (value ?? '').isEmpty || parseNominal(value!) == null
              ? 'Nominal harus lebih dari 0'
              : null,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          _tipe.isIncome ? 'Pemasukan' : 'Pengeluaran',
          style: AppTextStyles.caption.copyWith(
            color: _tipe.isIncome ? AppColors.incomePositive : AppColors.expenseNegative,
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
    return ref
        .watch(categoryListProvider)
        .when(
          loading: () => _FieldRow(
            label: 'Kategori',
            value: 'Memuat kategori...',
            valueColor: AppColors.textOnDarkSecondary,
            onTap: null,
            busy: true,
          ),
          error: (error, stack) => _FieldRow(
            label: 'Kategori',
            value: 'Gagal dimuat, ketuk untuk coba lagi',
            valueColor: AppColors.expenseNegative,
            onTap: () => ref.invalidate(categoryListProvider),
          ),
          data: (categories) {
            final selected = _selectedCategory(categories);
            return _FieldRow(
              label: 'Kategori',
              value:
                  selected?.nama ??
                  (categories.isEmpty ? 'Belum ada kategori' : 'Tanpa Kategori'),
              valueColor: selected == null
                  ? AppColors.textOnDarkSecondary
                  : AppColors.textOnDarkPrimary,
              onTap: () => _pickCategory(categories),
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
      onPressed: _saving ? null : _save,
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.peachBackground,
        foregroundColor: AppColors.textOnPeachPrimary,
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

  Future<void> _pickCategory(List<Category> categories) async {
    final chosen = await showModalBottomSheet<int?>(
      context: context,
      isScrollControlled: true,
      builder: (context) =>
          _CategoryPickerSheet(categories: categories, selectedId: _kategoriId),
    );
    if (!mounted || chosen == _noCategorySentinel) return;
    setState(() => _kategoriId = chosen);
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
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);

    final existing = widget.transaction;
    final draft =
        TransactionDraft(
          judul: _judul.text,
          nominal: _amount.text,
          tipe: _tipe,
          kategoriId: _kategoriId,
          tanggal: _tanggal,
          catatan: _catatan.text,
        ).toTransaction(
          id: existing?.id ?? 0,
          createdAt: existing?.createdAt ?? DateTime.now().millisecondsSinceEpoch,
        );

    final failure = await AsyncValue.guard(() async {
      final repo = ref.read(transactionRepositoryProvider);
      if (existing == null) {
        await repo.insert(draft);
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

const _noCategorySentinel = -1;

/// Material's date picker defaults to its own colours, which are neither token. This keeps the
/// picker on the dark sheet instead of dropping a light M3 surface into a Mode C screen.
abstract final class AppThemeOverrides {
  static ThemeData forPicker(BuildContext context) {
    final base = Theme.of(context);
    return base.copyWith(
      colorScheme: base.colorScheme.copyWith(
        surface: AppColors.darkSheetElevated,
        onSurface: AppColors.textOnDarkPrimary,
        primary: AppColors.peachBackground,
        onPrimary: AppColors.textOnPeachPrimary,
      ),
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
    final isIncome = type.isIncome;
    final foreground = !enabled
        ? AppColors.navInactiveOnDark
        : selected
        ? AppColors.textOnPeachPrimary
        : AppColors.textOnDarkSecondary;
    final accent = !enabled
        ? AppColors.navInactiveOnDark
        : selected
        ? (isIncome ? AppColors.incomeOnPeach : AppColors.expenseOnPeach)
        : (isIncome ? AppColors.incomePositive : AppColors.expenseNegative);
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
            color: selected ? AppColors.peachBackground : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(
              color: selected ? AppColors.peachBackground : AppColors.hairline,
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
    this.valueColor = AppColors.textOnDarkPrimary,
    this.busy = false,
  });

  final String label;
  final String value;
  final VoidCallback? onTap;
  final Color valueColor;

  /// Swaps the chevron for a spinner. A chevron on a row that cannot be tapped promises
  /// something the field is not currently able to do.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: InputDecorator(
        decoration: InputDecoration(labelText: label),
        child: Row(
          children: [
            Expanded(
              child: Text(
                value,
                style: AppTextStyles.bodyLarge.copyWith(color: valueColor),
              ),
            ),
            if (busy)
              const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.textOnDarkSecondary,
                ),
              )
            else
              const Icon(
                Icons.chevron_right,
                size: 20,
                color: AppColors.textOnDarkSecondary,
              ),
          ],
        ),
      ),
    );
  }
}

/// Tinted icons per DESIGN.md 3.1, with an explicit no-category row. Selecting it sets
/// `kategori_id` to null rather than inventing a placeholder category.
class _CategoryPickerSheet extends StatelessWidget {
  const _CategoryPickerSheet({required this.categories, required this.selectedId});

  final List<Category> categories;
  final int? selectedId;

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
              'Kategori',
              style: AppTextStyles.titleLarge.copyWith(
                color: AppColors.textOnDarkPrimary,
              ),
            ),
          ),
          if (categories.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.screenPadding,
                0,
                AppSizes.screenPadding,
                AppSpacing.md,
              ),
              child: Text(
                'Belum ada kategori. Buat dulu di tab Kategori, atau simpan transaksi ini '
                'tanpa kategori.',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textOnDarkSecondary,
                ),
              ),
            ),
          _CategoryRow(
            label: 'Tanpa Kategori',
            icon: Icons.block,
            accent: AppColors.categoryLainnya,
            selected: selectedId == null,
            onTap: () => Navigator.of(context).pop(_noCategorySentinel),
          ),
          for (final category in categories)
            _CategoryRow(
              label: category.nama,
              icon: iconForCode(category.iconCode),
              accent: Color(category.colorValue),
              selected: category.id == selectedId,
              onTap: () => Navigator.of(context).pop(category.id),
            ),
        ],
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.label,
    required this.icon,
    required this.accent,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color accent;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      selected: selected,
      leading: Container(
        width: AppSizes.categoryIconTile,
        height: AppSizes.categoryIconTile,
        decoration: BoxDecoration(
          color: CategoryStyle(color: accent, icon: icon).tiledBackground,
          borderRadius: BorderRadius.circular(AppRadius.card / 2),
        ),
        child: Icon(icon, color: accent, size: 20),
      ),
      title: Text(
        label,
        style: AppTextStyles.bodyLarge.copyWith(color: AppColors.textOnDarkPrimary),
      ),
      trailing: selected
          ? const Icon(Icons.check, color: AppColors.peachBackground, size: 20)
          : null,
    );
  }
}
