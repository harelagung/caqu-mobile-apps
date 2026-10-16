import 'package:caqu/design/app_palette.dart';
import 'package:caqu/design/app_text_styles.dart';
import 'package:flutter/material.dart';

/// Returns true only on the destructive action. The colour is a parameter because this dialog
/// opens on both canvases and the destructive token differs between them. Title and body carry
/// an explicit colour for the same reason: AlertDialog replaces the ambient DefaultTextStyle
/// over both slots rather than merging it, so a colourless style paints white on white.
Future<bool?> showConfirmDialog({
  required BuildContext context,
  required String title,
  required String body,
  required String confirmLabel,
  required Color destructiveColor,
  String cancelLabel = 'Batal',
}) => showDialog<bool>(
  context: context,
  builder: (context) => AlertDialog(
    title: Text(
      title,
      style: AppTextStyles.titleMedium.copyWith(color: context.palette.textPrimary),
    ),
    content: Text(
      body,
      style: AppTextStyles.bodyMedium.copyWith(color: context.palette.textPrimary),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(false),
        style: TextButton.styleFrom(foregroundColor: context.palette.textSecondary),
        child: Text(cancelLabel),
      ),
      TextButton(
        onPressed: () => Navigator.of(context).pop(true),
        style: TextButton.styleFrom(foregroundColor: destructiveColor),
        child: Text(confirmLabel),
      ),
    ],
  ),
);
