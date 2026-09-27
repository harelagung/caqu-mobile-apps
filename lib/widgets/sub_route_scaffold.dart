import 'package:caqu/design/app_colors.dart';
import 'package:caqu/widgets/app_bottom_nav_bar.dart';
import 'package:caqu/widgets/app_shell.dart';
import 'package:caqu/widgets/home_indicator_bar.dart';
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
    // it the bar sits on the window's black rather than on the dark canvas the other tabs use.
    return ColoredBox(
      color: AppColors.darkSheet,
      child: Column(
        children: [
          Expanded(child: child),
          AppBottomNavBar(
            activeIndex: 0,
            onTap: (index) {
              ref.read(selectedTabProvider.notifier).select(index);
              Navigator.of(context).pop();
            },
            activeColor: AppColors.navActiveOnDark,
            inactiveColor: AppColors.navInactiveOnDark,
          ),
          const HomeIndicatorBar(),
        ],
      ),
    );
  }
}
