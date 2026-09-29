import 'package:caqu/design/app_colors.dart';
import 'package:flutter/material.dart';

/// The back affordance for a `SheetScreen` that was pushed onto the stack.
///
/// One widget rather than an `IconButton` written twice, because the glyph, the colour and the
/// announced label all have to agree between Dompet and Laporan; three copies of a nav bar is how
/// this app's bar drifted once already.
///
/// [maybePop] rather than [pop] because a pushed route always has something to pop, and popping
/// nothing is a crash rather than a no-op.
class SheetBackButton extends StatelessWidget {
  const SheetBackButton({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Kembali',
      child: IconButton(
        onPressed: () => Navigator.of(context).maybePop(),
        icon: const Icon(Icons.arrow_back, color: AppColors.textOnPeachPrimary),
        tooltip: 'Kembali',
      ),
    );
  }
}
