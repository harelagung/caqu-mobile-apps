import 'package:caqu/design/app_colors.dart';
import 'package:caqu/features/report/presentation/laporan_screen.dart';
import 'package:caqu/features/transaction/presentation/riwayat_screen.dart';
import 'package:caqu/features/wallet/presentation/dompet_screen.dart';
import 'package:caqu/widgets/app_bottom_nav_bar.dart';
import 'package:caqu/widgets/app_shell.dart';
import 'package:caqu/widgets/category_tile.dart';
import 'package:caqu/widgets/sub_route_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_app.dart';

/// T27. Dompet and Laporan are pushed on top of [AppShell], so the shell's nav bar is not theirs to
/// inherit — and without one they were unreachable except by Back, which is what shipped. These
/// assert the bar is there, that Home stays lit because neither is a tab, and that choosing a tab
/// hands the state back to the shell instead of setting it here.
void main() {
  // Per test, not setUpAll: the shared-preferences mock is one instance, and a PIN configured by
  // the first test would leave the second on the lock screen, which has no Lanjut button.
  setUp(setUpWidgetTest);

  Future<void> openFromHome(WidgetTester tester, String tile) async {
    await tester.tap(find.widgetWithText(CategoryTile, tile));
    await tester.pumpAndSettle();
  }

  AppBottomNavBar subRouteBar(WidgetTester tester) => tester.widget<AppBottomNavBar>(
    find.descendant(
      of: find.byType(SubRouteScaffold),
      matching: find.byType(AppBottomNavBar),
    ),
  );

  AppBottomNavBar shellBar(WidgetTester tester) => tester.widget<AppBottomNavBar>(
    find.descendant(of: find.byType(AppShell), matching: find.byType(AppBottomNavBar)),
  );

  testWidgets('Dompet carries a bottom nav with Home lit, not a fourth tab', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpCaquApp(tester);
    await setUpPinAndUnlock(tester);

    // Home is peach above and dark below, and the bar is painted by the shell underneath the
    // IndexedStack — so its backdrop is darkSheet there too, not the peach header. Peaching the
    // icons on Home put #1A1A1A on #161616, 1.04:1, invisible.
    final onHome = shellBar(tester);
    expect(onHome.activeIndex, 0);
    expect(onHome.activeColor, AppColors.navActiveOnDark);
    expect(onHome.inactiveColor, AppColors.navInactiveOnDark);

    await openFromHome(tester, 'Dompet');

    expect(find.byType(DompetScreen), findsOneWidget);
    expect(find.byType(SubRouteScaffold), findsOneWidget);

    final bar = subRouteBar(tester);
    expect(bar.activeIndex, 0, reason: 'Home stays lit — Dompet is reached from Home');
    expect(bar.inactiveColor, AppColors.navInactiveOnDark);

    // AppShell gets its strip background from its Scaffold; a pushed route has no Scaffold, and
    // an unpainted strip leaves the bar on the window's black instead of the dark canvas.
    final backdrop = tester.widget<ColoredBox>(
      find.descendant(
        of: find.byType(SubRouteScaffold),
        matching: find.byType(ColoredBox),
      ),
    );
    expect(backdrop.color, AppColors.darkSheet);

    // The bar has to be usable, not decorative: picking a tab leaves this route and switches the
    // shell, so the two nav bars cannot both be live.
    await tester.tap(
      find.descendant(
        of: find.byType(SubRouteScaffold),
        matching: find.bySemanticsLabel('Riwayat'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(DompetScreen), findsNothing);
    expect(find.byType(SubRouteScaffold), findsNothing);
    final remaining = tester.widgetList<AppBottomNavBar>(find.byType(AppBottomNavBar));
    expect(remaining, hasLength(1), reason: 'the pushed route took its own bar with it');
    expect(remaining.single.activeIndex, 1, reason: 'the shell took the tab choice');

    semantics.dispose();
  }, timeout: const Timeout(Duration(seconds: 90)));

  testWidgets('Laporan carries a bottom nav with Home lit', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpCaquApp(tester);
    await setUpPinAndUnlock(tester);

    await openFromHome(tester, 'Laporan');

    expect(find.byType(LaporanScreen), findsOneWidget);
    expect(find.byType(SubRouteScaffold), findsOneWidget);
    expect(subRouteBar(tester).activeIndex, 0);

    // Riwayat, not Profil: Profil's QuickActionCards overflow under the fallback font, which
    // renders each glyph a full em wide and wraps "Kategori" onto a second line. That is a test
    // artefact — Sora fits it on one line on the device — but it throws, and nothing here needs
    // the third tab to prove the claim.
    await tester.tap(
      find.descendant(
        of: find.byType(SubRouteScaffold),
        matching: find.bySemanticsLabel('Riwayat'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(LaporanScreen), findsNothing);
    expect(find.byType(RiwayatScreen), findsOneWidget);
    expect(
      tester.widgetList<AppBottomNavBar>(find.byType(AppBottomNavBar)).single.activeIndex,
      1,
    );

    semantics.dispose();
  }, timeout: const Timeout(Duration(seconds: 90)));
}
