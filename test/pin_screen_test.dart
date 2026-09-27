import 'package:caqu/features/auth/presentation/create_pin_screen.dart';
import 'package:caqu/widgets/pin_dots.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('keypad registers digits and enables the action button', (tester) async {
    tester.view.physicalSize = const Size(1080, 2160);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: CreatePinScreen())),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(ErrorWidget), findsNothing);

    for (final digit in ['1', '2', '3', '4']) {
      await tester.tap(find.widgetWithText(InkWell, digit));
      await tester.pump();
    }

    expect(tester.widget<PinDots>(find.byType(PinDots)).filledCount, 4);
    expect(
      tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Lanjut')).onPressed,
      isNotNull,
    );
  });

  testWidgets('backspace clears an entered digit', (tester) async {
    tester.view.physicalSize = const Size(1080, 2160);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: CreatePinScreen())),
    );

    await tester.tap(find.widgetWithText(InkWell, '7'));
    await tester.pump();
    expect(tester.widget<PinDots>(find.byType(PinDots)).filledCount, 1);

    await tester.tap(find.bySemanticsLabel('Hapus'));
    await tester.pump();
    expect(tester.widget<PinDots>(find.byType(PinDots)).filledCount, 0);
  });
}
