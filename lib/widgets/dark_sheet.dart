import 'package:caqu/design/app_colors.dart';
import 'package:caqu/design/app_spacing.dart';
import 'package:flutter/material.dart';

/// The dark lower half of a Mode B screen. The child scrolls, never this.
class DarkSheet extends StatelessWidget {
  const DarkSheet({required this.headerHeight, required this.child, super.key});

  final double headerHeight;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.sheetTop)),
      child: Material(
        color: AppColors.darkSheet,
        child: SizedBox.expand(
          child: Padding(
            padding: EdgeInsets.only(top: headerHeight),
            child: child,
          ),
        ),
      ),
    );
  }
}
