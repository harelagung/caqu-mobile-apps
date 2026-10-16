import 'package:caqu/design/app_palette.dart';
import 'package:caqu/design/app_spacing.dart';
import 'package:caqu/design/app_text_styles.dart';
import 'package:flutter/material.dart';

/// 3x4 numeric keypad. Deliberately not a `TextField`: the soft keyboard on a lock screen is
/// slow and leaks the input method.
///
/// Digits are not shuffled — a stable layout is easier to hit, and this is not a threat model
/// worth a worse hit rate.
class PinKeypad extends StatelessWidget {
  const PinKeypad({required this.onDigit, required this.onBackspace, super.key});

  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;

  static const _keys = <(String, IconData?)>[
    ('1', null),
    ('2', null),
    ('3', null),
    ('4', null),
    ('5', null),
    ('6', null),
    ('7', null),
    ('8', null),
    ('9', null),
    ('', null),
    ('0', null),
    ('', Icons.backspace_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      mainAxisSpacing: AppSpacing.sm,
      crossAxisSpacing: AppSpacing.sm,
      childAspectRatio: 1.7,
      children: [
        for (final (digit, icon) in _keys)
          if (icon != null)
            _Key(
              label: 'Hapus',
              onTap: onBackspace,
              child: Icon(icon, color: context.palette.textPrimary, size: 24),
            )
          else if (digit.isEmpty)
            const SizedBox.shrink()
          else
            _Key(
              label: digit,
              onTap: () => onDigit(digit),
              child: Text(digit, style: AppTextStyles.amountLarge),
            ),
      ],
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({required this.label, required this.onTap, required this.child});

  final String label;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: AppSizes.minTouchTarget * 1.3,
        height: AppSizes.minTouchTarget,
        child: Semantics(
          label: label,
          button: true,
          child: InkWell(
            excludeFromSemantics: true,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            onTap: onTap,
            child: Center(child: child),
          ),
        ),
      ),
    );
  }
}
