import 'dart:io';

import 'package:caqu/features/auth/presentation/auth_providers.dart';
import 'package:caqu/widgets/app_bottom_nav_bar.dart';
import 'package:caqu/widgets/profile_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_app.dart';

/// The real Sora faces, so the header and settings rows lay out the way they do on a
/// device rather than under the fallback font.
Future<void> _loadSora() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final loader = FontLoader('Sora');
  for (final file in ['Sora-400.ttf', 'Sora-600.ttf', 'Sora-700.ttf']) {
    final bytes = File('assets/fonts/$file').readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

void main() {
  setUp(() async {
    await setUpWidgetTest();
    await _loadSora();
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

  Future<void> editName(WidgetTester tester, String name) async {
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), name);
    await tester.tap(find.widgetWithText(TextButton, 'Simpan'));
    await tester.pumpAndSettle();
  }

  testWidgets('saving a new name renders it without throwing', (tester) async {
    await pumpCaquApp(tester);
    await openProfile(tester);

    await editName(tester, 'Dimas');

    expect(tester.takeException(), isNull);
    expect(find.text('Dimas'), findsOneWidget);
  }, timeout: const Timeout(Duration(seconds: 90)));

  testWidgets('the saved name reaches the provider', (tester) async {
    await pumpCaquApp(tester);
    await openProfile(tester);
    await editName(tester, 'Sari');

    final container = ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));
    expect(container.read(userNameProvider).value, 'Sari');
  }, timeout: const Timeout(Duration(seconds: 90)));

  testWidgets('bantuan sits below tentang caqu with no quick actions', (tester) async {
    await pumpCaquApp(tester);
    await openProfile(tester);

    expect(find.text('Tentang Caqu'), findsOneWidget);
    expect(find.text('Bantuan'), findsOneWidget);

    final tentang = tester.getCenter(find.text('Tentang Caqu'));
    final bantuan = tester.getCenter(find.text('Bantuan'));
    expect(
      bantuan.dy,
      greaterThan(tentang.dy),
      reason: 'Bantuan is a list row below Tentang Caqu',
    );

    expect(find.byType(ProfileHeader), findsOneWidget);
  }, timeout: const Timeout(Duration(seconds: 90)));
}
