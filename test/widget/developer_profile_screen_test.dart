import 'package:caqu/design/app_theme.dart';
import 'package:caqu/features/auth/presentation/developer_profile_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_app.dart';

void main() {
  setUp(setUpWidgetTest);

  testWidgets('lists every member in a two-column grid', (tester) async {
    tester.view.physicalSize = const Size(1080, 2160);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(Brightness.light),
        home: const DeveloperProfileScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Biodata Pengembang'), findsOneWidget);
    expect(find.text('NIM 19231641'), findsOneWidget);
    expect(find.text('NIM 19230018'), findsOneWidget);
    expect(find.text('NIM 19230386'), findsOneWidget);
    expect(find.text('NIM 19230599'), findsOneWidget);
    expect(find.text('NIM 19231048'), findsOneWidget);
    expect(find.text('NIM 19231054'), findsOneWidget);
    expect(find.text('Harel Agung Nugroho'), findsOneWidget);
    expect(find.text('Friska Rani Puspa'), findsOneWidget);
    expect(find.text('Vanny Valisa'), findsOneWidget);
    expect(find.text('Fahmi Aji'), findsOneWidget);
    expect(find.text('Nilam Kharisma'), findsOneWidget);
    expect(find.text('Gemitha Parama Emilda Putri'), findsOneWidget);

    final first = tester.getTopLeft(find.text('Harel Agung Nugroho'));
    final second = tester.getTopLeft(find.text('Friska Rani Puspa'));
    final third = tester.getTopLeft(find.text('Vanny Valisa'));

    expect(second.dy, first.dy);
    expect(third.dy, greaterThan(first.dy));
    expect(tester.takeException(), isNull);
  });
}
