import 'package:caqu/core/utils/app_version.dart';
import 'package:caqu/design/app_palette.dart';
import 'package:caqu/design/app_spacing.dart';
import 'package:caqu/design/app_text_styles.dart';
import 'package:caqu/widgets/icon_text_row.dart';
import 'package:flutter/material.dart';

/// Not a licence document, which `DESIGN.md` 6 cut. Three lines on what the app is and is not,
/// because the honest boundaries are the part a user cannot see from the icon.
Future<void> showTentangCaquSheet(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  builder: (context) => SafeArea(
    child: Padding(
      padding: EdgeInsets.fromLTRB(
        AppSizes.screenPadding,
        AppSpacing.md,
        AppSizes.screenPadding,
        AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Caqu',
            style: AppTextStyles.titleLarge.copyWith(color: context.palette.textPrimary),
          ),
          Text(
            appVersionLabel,
            style: AppTextStyles.caption.copyWith(color: context.palette.textSecondary),
          ),
          const SizedBox(height: AppSpacing.lg),
          const IconTextRow(
            icon: Icons.edit_note_outlined,
            text:
                'Caqu adalah catatan pengeluaran dan pemasukan harian. Transaksi, kategori, '
                'dan dompet disimpan di perangkat ini.',
          ),
          const IconTextRow(
            icon: Icons.cloud_off_outlined,
            text:
                'Caqu tidak pernah terhubung ke internet. Tidak ada akun, tidak ada server, '
                'dan tidak ada sinkronisasi antar perangkat.',
          ),
          const IconTextRow(
            icon: Icons.document_scanner_outlined,
            text:
                'Pindai struk opsional mengirim foto ke layanan AI untuk dibaca; '
                'data lain tetap di perangkat ini.',
          ),
          const IconTextRow(
            icon: Icons.phonelink_lock_outlined,
            text:
                'PIN hanya mengunci akses ke aplikasi. Data di perangkat ini tetap bisa dibaca '
                'oleh siapa pun yang memegang perangkat.',
          ),
        ],
      ),
    ),
  ),
);
