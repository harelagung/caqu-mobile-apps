import 'package:caqu/design/app_colors.dart';
import 'package:caqu/widgets/app_bottom_nav_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpBar(WidgetTester tester, int activeIndex) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppBottomNavBar(
            activeIndex: activeIndex,
            onTap: (_) {},
            activeColor: AppColors.navActive,
            inactiveColor: AppColors.navInactive,
          ),
        ),
      ),
    );
  }

  testWidgets('slot aktif filled 28 penuh, nonaktif outline 22 pudar', (tester) async {
    await pumpBar(tester, 0);

    final active = tester.widget<Icon>(find.byIcon(Icons.home));
    expect(active.size, 28);
    expect(active.color, AppColors.navActive);

    final inactive = tester.widget<Icon>(find.byIcon(Icons.category_outlined));
    expect(inactive.size, 22);
    expect(inactive.color, AppColors.navInactive.withValues(alpha: 0.85));

    expect(find.byIcon(Icons.category), findsNothing);
    expect(find.byIcon(Icons.home_outlined), findsNothing);
  });

  testWidgets('pindah tab memindahkan gaya aktif', (tester) async {
    await pumpBar(tester, 2);

    final active = tester.widget<Icon>(find.byIcon(Icons.category));
    expect(active.size, 28);
    expect(active.color, AppColors.navActive);

    expect(find.byIcon(Icons.home_outlined), findsOneWidget);
    expect(find.byIcon(Icons.home), findsNothing);
  });
}
