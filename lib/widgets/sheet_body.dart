import 'package:caqu/design/app_palette.dart';
import 'package:caqu/design/app_spacing.dart';
import 'package:flutter/material.dart';

class SheetBody extends StatelessWidget {
  const SheetBody({required this.headerHeight, required this.child, super.key});

  final double headerHeight;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.sheetTop)),
      child: Material(
        color: context.palette.sheet,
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
