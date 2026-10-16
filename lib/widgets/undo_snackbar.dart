import 'package:caqu/design/app_palette.dart';
import 'package:caqu/design/app_text_styles.dart';
import 'package:flutter/material.dart';

/// Shows the one snackbar a delete offers, with its undo action.
///
/// A single entry point rather than a widget to pass to `showSnackBar`, because two callers
/// otherwise each spell "Urungkan" and each remember to hide the snackbar already on screen —
/// two undo actions at once is the one case where the user cannot tell which row they undo.
class UndoSnackbar {
  const UndoSnackbar._();

  static const undoLabel = 'Urungkan';

  static void show(
    BuildContext context, {
    required String message,
    required VoidCallback onUndo,
  }) {
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: AppTextStyles.bodyMedium.copyWith(color: context.palette.snackbarText),
          ),
          duration: const Duration(seconds: 5),
          action: SnackBarAction(label: undoLabel, onPressed: onUndo),
        ),
      );
  }
}
