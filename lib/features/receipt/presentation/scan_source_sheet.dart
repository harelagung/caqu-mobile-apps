import 'package:caqu/design/app_palette.dart';
import 'package:caqu/design/app_spacing.dart';
import 'package:caqu/design/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

Future<XFile?> showScanSourceSheet(BuildContext context, {ImagePicker? imagePicker}) =>
    showModalBottomSheet<XFile?>(
      context: context,
      builder: (sheetContext) =>
          _ScanSourceSheet(imagePicker: imagePicker ?? ImagePicker()),
    );

class _ScanSourceSheet extends StatelessWidget {
  const _ScanSourceSheet({required this.imagePicker});

  final ImagePicker imagePicker;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        children: [
          _SourceRow(
            icon: Icons.photo_camera_outlined,
            label: 'Ambil Foto',
            onTap: () => _pick(context, ImageSource.camera),
          ),
          _SourceRow(
            icon: Icons.photo_library_outlined,
            label: 'Pilih dari Galeri',
            onTap: () => _pick(context, ImageSource.gallery),
          ),
        ],
      ),
    );
  }

  Future<void> _pick(BuildContext context, ImageSource source) async {
    final file = await imagePicker.pickImage(
      source: source,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 80,
    );
    if (!context.mounted) {
      return;
    }
    Navigator.of(context).pop(file);
  }
}

class _SourceRow extends StatelessWidget {
  const _SourceRow({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.card)),
      leading: Icon(icon, size: 20, color: context.palette.focusBorder),
      title: Text(
        label,
        style: AppTextStyles.bodyMedium.copyWith(color: context.palette.textPrimary),
      ),
    );
  }
}
