import 'package:caqu/design/app_colors.dart';
import 'package:caqu/features/auth/presentation/profile_screen.dart';
import 'package:caqu/features/category/presentation/category_list_screen.dart';
import 'package:caqu/features/transaction/presentation/home_screen.dart';
import 'package:caqu/features/transaction/presentation/riwayat_screen.dart';
import 'package:caqu/widgets/app_bottom_nav_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final selectedTabProvider = NotifierProvider<SelectedTab, int>(SelectedTab.new);

class SelectedTab extends Notifier<int> {
  @override
  int build() => 0;

  void select(int index) => state = index;
}

/// The four tabs, and the nav bar they share.
///
/// Dompet and Laporan are pushed on top of this rather than sitting in the IndexedStack, so they
/// get [SubRouteScaffold] instead. The bar itself is one widget either way — four screens each
/// carrying their own is how they drift out of alignment. It sits on `darkSheet` on all six
/// screens, including Home: the peach is a header there, not the bar's backdrop, so the bar takes
/// the dark pair unconditionally.
class AppShell extends ConsumerWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = ref.watch(selectedTabProvider);
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: IndexedStack(
              index: index,
              children: const [
                HomeScreen(),
                RiwayatScreen(),
                CategoryListScreen(),
                ProfileScreen(),
              ],
            ),
          ),
          AppBottomNavBar(
            activeIndex: index,
            onTap: ref.read(selectedTabProvider.notifier).select,
            activeColor: AppColors.navActiveOnDark,
            inactiveColor: AppColors.navInactiveOnDark,
          ),
        ],
      ),
    );
  }
}
