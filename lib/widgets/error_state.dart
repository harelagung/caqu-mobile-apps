import 'package:caqu/design/app_colors.dart';
import 'package:caqu/design/app_spacing.dart';
import 'package:caqu/design/app_text_styles.dart';
import 'package:flutter/material.dart';

/// Names the failure and offers the one action that clears it. A bare spinner or a bare
/// "Something went wrong" leaves the user with nothing to do.
class ErrorState extends StatelessWidget {
  const ErrorState({
    required this.message,
    required this.onRetry,
    this.canvas = StateCanvas.sheet,
    super.key,
  });

  final String message;
  final VoidCallback onRetry;
  final StateCanvas canvas;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, color: canvas.danger(context), size: 32),
            const SizedBox(height: AppSpacing.md),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium.copyWith(
                color: canvas.primaryText(context),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(foregroundColor: canvas.accent(context)),
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}
