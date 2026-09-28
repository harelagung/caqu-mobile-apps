import 'package:caqu/app.dart';
import 'package:caqu/features/auth/presentation/auth_providers.dart';
import 'package:caqu/widgets/category_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_app.dart';

/// The app lock is off until Profile turns it on, so nothing else in the suite ever reaches
/// [Locked] being satisfied. These assert both halves of the gate: off means straight through, on
/// means the lock screen really is in the way and only the right digits open it.
///
/// The PIN is written through the repository rather than by driving `CreatePinScreen`, because the
/// interesting half here is the gate, not the keypad — `pin_screen_test.dart` already covers the
/// keypad. The value is not a production PIN: the hash is salted per install, so a wrong guess
/// cannot be masked by a cached one.
const _pin = '1111';

Future<void> _tapDigits(WidgetTester tester, String digits) async {
  for (final digit in digits.split('')) {
    await tester.tap(find.widgetWithText(InkWell, digit));
    await tester.pump();
  }
}

ProviderContainer _containerOf(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(CaquApp)));

void main() {
  setUp(setUpWidgetTest);

  testWidgets('with no PIN the app opens straight to Home', (tester) async {
    await pumpCaquApp(tester);

    expect(find.text('Masukkan PIN'), findsNothing);
    expect(find.byType(CategoryTile), findsNWidgets(4));
  });

  testWidgets('a configured PIN gates the app until the right digits arrive', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpCaquApp(tester);
    expect(find.byType(CategoryTile), findsNWidgets(4));

    final container = _containerOf(tester);
    await tester.runAsync(() async {
      await container.read(pinRepositoryProvider).setPin(_pin);
      await container.read(pinConfiguredProvider.notifier).refresh();
    });
    await tester.pumpAndSettle();

    // Locked.build() is true from the start, so arming the lock is enough: the shell is already
    // built underneath and the overlay goes up on top of it.
    //
    // The tiles are still in the tree here, and deliberately so — `_ShellWithLock` keeps AppShell
    // mounted under the overlay so unlocking costs a repaint. What must be true is that the
    // opaque `PinScreenShell` is over them, which is what this asserts. It also means PRD US-2's
    // "no transaction data is rendered anywhere" is only true of the screen, not of the tree.
    expect(find.text('Masukkan PIN'), findsOneWidget);
    expect(find.byType(CategoryTile), findsNWidgets(4));

    await _tapDigits(tester, '9999');
    await tester.pumpAndSettle();

    expect(find.text('PIN salah'), findsOneWidget);
    expect(find.text('Masukkan PIN'), findsOneWidget);

    await _tapDigits(tester, _pin);
    await tester.pumpAndSettle();

    expect(find.text('Masukkan PIN'), findsNothing);

    semantics.dispose();
  }, timeout: const Timeout(Duration(seconds: 90)));
}
