import 'package:caqu/design/app_palette.dart';
import 'package:caqu/widgets/app_bottom_nav_bar.dart';
import 'package:caqu/widgets/app_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Nav bar for a screen pushed on top of [AppShell].
///
/// Dompet and Laporan are reached from Home rather than from a tab, so the Home slot stays lit
/// while they are open. Picking a tab has to return to the shell first — the tab state lives
/// there, and these screens are not in its IndexedStack.
class SubRouteScaffold extends ConsumerWidget {
  const SubRouteScaffold({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Not Scaffold, because the pushed screen supplies its own Material and would fight it. Only
    // the strip behind the bar needs painting: AppShell gets this from its Scaffold, and without
    // it the bar floats over the window's black rather than over the sheet the other tabs use.
    return ColoredBox(
      color: context.palette.sheet,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(child: child),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: AppBottomNavBar(
              activeIndex: 0,
              onTap: (index) {
                ref.read(selectedTabProvider.notifier).select(index);
                Navigator.of(context).pop();
              },
              activeColor: context.palette.navActive,
              inactiveColor: context.palette.navInactive,
            ),
          ),
        ],
      ),
    );
  }
}
