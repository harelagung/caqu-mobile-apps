import 'package:caqu/core/utils/necessity_format.dart';
import 'package:caqu/design/app_colors.dart';
import 'package:caqu/design/app_palette.dart';
import 'package:caqu/design/app_spacing.dart';
import 'package:caqu/design/app_text_styles.dart';
import 'package:caqu/design/category_style.dart';
import 'package:caqu/features/category/domain/category.dart';
import 'package:caqu/features/category/presentation/category_providers.dart';
import 'package:caqu/widgets/confirm_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Fixed so the field does not grow when a validation message appears. Flutter's `errorText` adds
/// its height on demand, which pushed the save button out of the scroll view at the exact moment
/// the user needs to press it again.
const _nameErrorSlotHeight = 20.0;

/// Mode C. One screen for create and edit, because the two differ only in which row they write
/// and a second copy of these controls would drift.
///
/// Deleting lives in the app bar rather than on a swipe or a long press: the list stays exactly
/// the row layout `DESIGN.md` 5.10 specifies, and the one control that destroys data is the one
/// the user can see.
class CategoryFormScreen extends ConsumerStatefulWidget {
  const CategoryFormScreen({this.category, super.key});

  final Category? category;

  @override
  ConsumerState<CategoryFormScreen> createState() => _CategoryFormScreenState();
}

class _CategoryFormScreenState extends ConsumerState<CategoryFormScreen> {
  late final TextEditingController _nama;

  /// One channel for both failures, because the empty name and the taken name are the same
  /// problem to the user: this name cannot be saved. `FormFieldState` has no public error setter,
  /// so an async duplicate check cannot reuse `TextFormField`'s validator.
  String? _nameError;

  late int _colorValue;
  late int _iconCode;
  late int _tingkatKebutuhan;
  bool _saving = false;

  bool get _isEditing => widget.category != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.category;
    _nama = TextEditingController(text: existing?.nama ?? '');
    _colorValue = existing?.colorValue ?? categoryColorOptions.first.toARGB32();
    _iconCode = existing?.iconCode ?? categoryIconOptions.first.codePoint;
    _tingkatKebutuhan = existing?.tingkatKebutuhan ?? 3;
  }

  @override
  void dispose() {
    _nama.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        appBar: AppBar(
          title: Text(_isEditing ? 'Edit Kategori' : 'Tambah Kategori'),
          leading: IconButton(
            tooltip: 'Tutup',
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.of(context).pop(),
          ),
          actions: [
            if (_isEditing)
              IconButton(
                tooltip: 'Hapus kategori',
                icon: const Icon(Icons.delete_outline),
                color: context.palette.expenseNegative,
                onPressed: _saving ? null : _confirmDelete,
              ),
          ],
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSizes.screenPadding,
              AppSpacing.md,
              AppSizes.screenPadding,
              AppSpacing.xl,
            ),
            children: [
              _preview(context),
              const SizedBox(height: AppSpacing.xl),
              TextField(
                controller: _nama,
                autofocus: !_isEditing,
                textInputAction: TextInputAction.done,
                textCapitalization: TextCapitalization.sentences,
                maxLines: 1,
                onChanged: (_) {
                  if (_nameError != null) setState(() => _nameError = null);
                },
                onSubmitted: (_) => _save(),
                decoration: InputDecoration(
                  labelText: 'Nama kategori',
                  hintText: 'Contoh: Cicilan',
                  error: SizedBox(
                    height: _nameErrorSlotHeight,
                    child: _nameError == null
                        ? null
                        : Text(
                            _nameError!,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: context.palette.expenseNegative,
                            ),
                          ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              _sectionLabel(context, 'Warna'),
              const SizedBox(height: AppSpacing.sm),
              _colorRow(),
              const SizedBox(height: AppSpacing.xl),
              _sectionLabel(context, 'Ikon'),
              const SizedBox(height: AppSpacing.sm),
              _iconGrid(),
              const SizedBox(height: AppSpacing.xl),
              _sectionLabel(context, 'Tingkat kebutuhan'),
              const SizedBox(height: AppSpacing.sm),
              _necessityPicker(context),
              const SizedBox(height: AppSpacing.xl),
              _saveButton(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionLabel(BuildContext context, String text) => Text(
    text,
    style: AppTextStyles.titleMedium.copyWith(color: context.palette.textSecondary),
  );

  /// The choice rendered the way the list will render it, so picking is not an act of faith.
  Widget _preview(BuildContext context) {
    final style = styleFor(_colorValue, _iconCode);
    return Center(
      child: Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          color: style.tiledBackground(context),
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: Icon(style.icon, color: style.ink(context), size: 36),
      ),
    );
  }

  Widget _colorRow() => Wrap(
    spacing: AppSpacing.md,
    runSpacing: AppSpacing.md,
    children: [
      for (final color in categoryColorOptions)
        _Swatch(
          color: color,
          selected: color.toARGB32() == _colorValue,
          onTap: () => setState(() => _colorValue = color.toARGB32()),
        ),
    ],
  );

  Widget _iconGrid() {
    final selected = styleFor(_colorValue, _iconCode);
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: AppSizes.categoryIconPickerTile,
        mainAxisSpacing: AppSpacing.sm,
        crossAxisSpacing: AppSpacing.sm,
        childAspectRatio: 1,
      ),
      itemCount: categoryIconOptions.length,
      itemBuilder: (context, index) {
        final icon = categoryIconOptions[index];
        final isSelected = icon.codePoint == _iconCode;
        return _IconTile(
          icon: icon,
          selected: isSelected,
          accent: isSelected ? selected.color : context.palette.textSecondary,
          onTap: () => setState(() => _iconCode = icon.codePoint),
        );
      },
    );
  }

  Widget _necessityPicker(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (var value = 1; value <= 5; value++)
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: value == 5 ? 0 : AppSpacing.xs),
                  child: _NecessityOption(
                    value: value,
                    selected: _tingkatKebutuhan == value,
                    onTap: () => setState(() => _tingkatKebutuhan = value),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          '${necessityLabel(_tingkatKebutuhan)}. Semakin tinggi tingkat kebutuhan, semakin '
          'rendah prioritas penghematannya.',
          style: AppTextStyles.bodySmall.copyWith(color: context.palette.textSecondary),
        ),
      ],
    );
  }

  Widget _saveButton(BuildContext context) => FilledButton(
    onPressed: _saving ? null : _save,
    style: FilledButton.styleFrom(
      backgroundColor: context.palette.focusBorder,
      foregroundColor: context.palette.focusForeground,
      minimumSize: const Size.fromHeight(AppSizes.minTouchTarget),
    ),
    child: Text(_isEditing ? 'Simpan Perubahan' : 'Simpan Kategori'),
  );

  Future<void> _save() async {
    if (_saving) return;
    final nama = _nama.text.trim();
    if (nama.isEmpty) {
      setState(() => _nameError = 'Nama kategori wajib diisi');
      return;
    }

    final existing = widget.category;
    final duplicate = await AsyncValue.guard(
      () => ref
          .read(categoryRepositoryProvider)
          .nameExists(nama, excludingId: existing?.id ?? 0),
    );
    if (!mounted) return;
    if (duplicate.hasError) {
      _reportFailure('Gagal memeriksa nama kategori');
      return;
    }
    if (duplicate.value ?? false) {
      setState(() => _nameError = 'Kategori sudah ada');
      return;
    }

    setState(() => _saving = true);
    final failure = await AsyncValue.guard(() async {
      final repo = ref.read(categoryRepositoryProvider);
      if (existing == null) {
        await repo.insert(
          Category(
            id: 0,
            nama: nama,
            iconCode: _iconCode,
            colorValue: _colorValue,
            createdAt: DateTime.now().millisecondsSinceEpoch,
            tingkatKebutuhan: _tingkatKebutuhan,
          ),
        );
      } else {
        await repo.update(
          existing.copyWith(
            nama: nama,
            iconCode: _iconCode,
            colorValue: _colorValue,
            tingkatKebutuhan: _tingkatKebutuhan,
          ),
        );
      }
    });

    if (!mounted) return;
    setState(() => _saving = false);
    if (failure.hasError) {
      // The form stays populated: a failed save that clears the fields destroys the user's typing.
      _reportFailure('Gagal menyimpan kategori');
      return;
    }
    _invalidateCategories();
    Navigator.of(context).pop();
  }

  Future<void> _confirmDelete() async {
    final existing = widget.category;
    if (existing == null) return;
    final repo = ref.read(categoryRepositoryProvider);

    final count = await AsyncValue.guard(() => repo.countTransactions(existing.id));
    if (!mounted) return;
    if (count.hasError) {
      _reportFailure('Gagal menghitung transaksi');
      return;
    }

    final affected = count.value ?? 0;
    final confirmed = await showConfirmDialog(
      context: context,
      title: 'Hapus ${existing.nama}?',
      body: affected == 0
          ? 'Kategori ini belum dipakai transaksi.'
          : 'Kategori ini dipakai $affected transaksi. Transaksi akan tetap ada tanpa kategori.',
      confirmLabel: 'Hapus',
      destructiveColor: context.palette.expenseNegative,
    );
    if (confirmed != true || !mounted) return;

    final failure = await AsyncValue.guard(() => repo.delete(existing.id));
    if (!mounted) return;
    if (failure.hasError) {
      _reportFailure('Gagal menghapus kategori');
      return;
    }
    _invalidateCategories();
    Navigator.of(context).pop();
  }

  void _invalidateCategories() {
    ref.invalidate(categoryListProvider);
    ref.invalidate(categoryCountsProvider);
  }

  void _reportFailure(String message) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

/// A colour choice. The hit box is [AppSizes.minTouchTarget] and the circle inside it is
/// [AppSizes.colorSwatchSize], because a 40 dp circle is under the 44 dp floor for a control the
/// user has to hit precisely rather than swipe past.
class _Swatch extends StatelessWidget {
  const _Swatch({required this.color, required this.selected, required this.onTap});

  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: 'Warna kategori',
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: AppSizes.minTouchTarget,
          height: AppSizes.minTouchTarget,
          child: Center(
            child: Container(
              width: AppSizes.colorSwatchSize,
              height: AppSizes.colorSwatchSize,
              alignment: Alignment.center,
              decoration: BoxDecoration(shape: BoxShape.circle, color: color),
              // Near-black on every one of the eight, which are all light enough to carry it.
              // A ring outside the circle would have to fight the circle's own edge instead.
              child: selected
                  ? const Icon(Icons.check, size: 22, color: AppColors.textOnBrandPrimary)
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

class _NecessityOption extends StatelessWidget {
  const _NecessityOption({
    required this.value,
    required this.selected,
    required this.onTap,
  });

  final int value;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: 'Tingkat kebutuhan $value',
      child: Material(
        color: selected ? palette.focusBorder : palette.sheetElevated,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          onTap: onTap,
          child: Container(
            height: AppSizes.minTouchTarget,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(
                color: selected ? palette.focusBorder : palette.inputBorder,
              ),
            ),
            child: Text(
              '$value',
              style: AppTextStyles.titleMedium.copyWith(
                color: selected ? palette.focusForeground : palette.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _IconTile extends StatelessWidget {
  const _IconTile({
    required this.icon,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ink = selected
        ? CategoryStyle(color: accent, icon: icon).ink(context)
        : context.palette.textSecondary;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected
            ? Color.alphaBlend(
                accent.withValues(alpha: CategoryStyle.tileTint),
                context.palette.sheetElevated,
              )
            : context.palette.sheetElevated,
        borderRadius: BorderRadius.circular(AppRadius.card),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(
                color: selected ? ink : context.palette.inputBorder,
                width: selected ? 2 : 1,
              ),
            ),
            child: Icon(icon, color: ink, size: 24),
          ),
        ),
      ),
    );
  }
}
