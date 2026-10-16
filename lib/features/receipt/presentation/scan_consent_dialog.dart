import 'package:caqu/design/app_palette.dart';
import 'package:caqu/widgets/confirm_dialog.dart';
import 'package:flutter/material.dart';

Future<bool?> showScanConsentDialog(BuildContext context) => showConfirmDialog(
  context: context,
  title: 'Kirim foto struk?',
  body:
      'Foto struk dikirim ke layanan AI untuk dibaca dan tidak disimpan oleh Caqu. '
      'Data transaksi lain tetap ada di perangkatmu.',
  confirmLabel: 'Lanjutkan',
  destructiveColor: context.palette.focusBorder,
);
