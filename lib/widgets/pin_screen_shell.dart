import 'package:caqu/design/app_palette.dart';
import 'package:caqu/design/app_spacing.dart';
import 'package:caqu/design/app_text_styles.dart';
import 'package:caqu/widgets/pin_keypad.dart';
import 'package:caqu/widgets/pin_dots.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The Mode C shell both PIN screens sit on. Slots rather than a copy of the layout, so the two
/// screens cannot drift apart.
class PinScreenShell extends StatelessWidget {
  const PinScreenShell({
    required this.subtitle,
    required this.filledCount,
    required this.errorTick,
    required this.onDigit,
    required this.onBackspace,
    required this.errorLine,
    required this.actionSlot,
    super.key,
  });

  final String subtitle;
  final int filledCount;
  final int errorTick;
  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final Widget errorLine;
  final Widget actionSlot;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Material(
        color: context.palette.sheet,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
            child: Column(
              children: [
                const Spacer(flex: 2),
                Text(
                  'Caqu',
                  style: AppTextStyles.displayHeading.copyWith(
                    color: context.palette.focusBorder,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  subtitle,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: context.palette.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                PinDots(filledCount: filledCount, errorTick: errorTick),
                SizedBox(height: AppTextStyles.caption.fontSize! + 8),
                errorLine,
                const Spacer(flex: 3),
                PinKeypad(onDigit: onDigit, onBackspace: onBackspace),
                const SizedBox(height: AppSpacing.lg),
                actionSlot,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The error line is a fixed-height slot so the keypad does not jump on every wrong entry.
class PinErrorLine extends StatelessWidget {
  const PinErrorLine({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Text(
      message,
      textAlign: TextAlign.center,
      style: AppTextStyles.caption.copyWith(color: context.palette.expenseNegative),
    );
  }
}

class PinActionButton extends StatelessWidget {
  const PinActionButton({required this.label, required this.onPressed, super.key});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      width: double.infinity,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: context.palette.focusBorder,
          foregroundColor: context.palette.focusForeground,
          disabledBackgroundColor: context.palette.hairline,
          disabledForegroundColor: context.palette.textSecondary,
          textStyle: AppTextStyles.titleMedium,
        ),
        child: Text(label),
      ),
    );
  }
}
