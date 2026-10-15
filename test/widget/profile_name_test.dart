import 'dart:io';

import 'package:caqu/features/auth/presentation/auth_providers.dart';
import 'package:caqu/widgets/app_bottom_nav_bar.dart';
import 'package:caqu/widgets/profile_header.dart';
import 'package:caqu/widgets/quick_action_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_app.dart';

/// The real Sora faces, so the quick action labels lay out the way they do on a device. Without
/// them the fallback renders each glyph a full em wide, "Kategori" wraps, and
/// `quick_action_card.dart` overflows — a test artefact, not a layout bug.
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
        matching: find.byIcon(Icons.person),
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

  testWidgets('the header name clears the quick action band', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpCaquApp(tester);
    await openProfile(tester);
    await editName(tester, 'Dimas');

    final name = tester.getRect(find.text('Dimas'));
    final card = tester.getRect(find.byType(QuickActionCard).first);
    expect(
      name.bottom,
      lessThanOrEqualTo(card.top),
      reason: 'the cards straddle the seam below the header, not over it',
    );

    expect(find.byType(ProfileHeader), findsOneWidget);
    semantics.dispose();
  }, timeout: const Timeout(Duration(seconds: 90)));
}
