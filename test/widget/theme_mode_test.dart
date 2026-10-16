import 'package:caqu/design/app_palette.dart';
import 'package:caqu/features/auth/domain/theme_repository.dart';
import 'package:caqu/features/auth/presentation/auth_providers.dart';
import 'package:caqu/widgets/app_bottom_nav_bar.dart';
import 'package:caqu/widgets/app_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_app.dart';

Brightness shellBrightness(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(AppShell))).brightness;

void main() {
  setUp(() async {
    await setUpWidgetTest();
  });

  Future<void> openProfile(WidgetTester tester) async {
    await tester.tap(
      find.descendant(
        of: find.byType(AppBottomNavBar),
        matching: find.byIcon(Icons.person_outline),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('default mengikuti terang HP', (tester) async {
    await pumpCaquApp(tester);

    expect(shellBrightness(tester), Brightness.light);
  }, timeout: const Timeout(Duration(seconds: 90)));

  testWidgets('memilih Gelap menggelapkan sheet dan tersimpan', (tester) async {
    await pumpCaquApp(tester);
    await openProfile(tester);

    await tester.tap(find.text('Mode Tampilan'));
    await tester.pumpAndSettle();
    expect(find.text('Gelap'), findsOneWidget);

    await tester.tap(find.text('Gelap'));
    await tester.pumpAndSettle();

    expect(shellBrightness(tester), Brightness.dark);
    final container = ProviderScope.containerOf(tester.element(find.byType(AppShell)));
    expect(container.read(themeChoiceProvider).value, ThemeChoice.dark);
    expect(find.text('Gelap'), findsOneWidget);
  }, timeout: const Timeout(Duration(seconds: 90)));

  testWidgets('ikon nonaktif pudar di kedua mode', (tester) async {
    await pumpCaquApp(tester);

    Icon faded(IconData icon) => tester.widget<Icon>(find.byIcon(icon));
    expect(
      faded(Icons.person_outline).color,
      AppPalette.light.navInactive.withValues(alpha: AppPalette.light.inactiveNavOpacity),
    );

    final container = ProviderScope.containerOf(tester.element(find.byType(AppShell)));
    await container.read(themeChoiceProvider.notifier).write(ThemeChoice.dark);
    await tester.pumpAndSettle();

    expect(
      faded(Icons.person_outline).color,
      AppPalette.dark.navInactive.withValues(alpha: AppPalette.dark.inactiveNavOpacity),
    );
  }, timeout: const Timeout(Duration(seconds: 90)));
}
