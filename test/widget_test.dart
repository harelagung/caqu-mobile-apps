import 'dart:async';

import 'package:caqu/app.dart';
import 'package:caqu/core/db/database_providers.dart';
import 'package:caqu/widgets/category_tile.dart';
import 'package:caqu/widgets/error_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/test_app.dart';

/// The root gate. It used to be a splash with no way out: a database that would not open left the
/// app there forever with nothing in the log, which is exactly how a broken migration shipped
/// unnoticed. These cover the three outcomes — open, still opening, failed.
void main() {
  setUp(setUpWidgetTest);

  testWidgets('CaquApp builds a MaterialApp and opens to Home', (tester) async {
    await pumpCaquApp(tester);

    expect(find.byType(MaterialApp), findsOneWidget);
    expect((tester.widget(find.byType(MaterialApp)) as MaterialApp).title, 'Caqu');
    expect(find.byType(CategoryTile), findsNWidgets(4));
  });

  testWidgets('a gate that cannot resolve keeps the splash', (tester) async {
    tester.view.physicalSize = const Size(1080, 2160);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);

    // Never completes, so the gate is still loading rather than failed.
    final hanging = Completer<void>();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseReadyProvider.overrideWith((ref) => hanging.future)],
        child: const CaquApp(),
      ),
    );
    await tester.pump();

    expect(find.byType(ErrorState), findsNothing);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('a gate that fails offers a retry, not a silent splash', (tester) async {
    tester.view.physicalSize = const Size(1080, 2160);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseReadyProvider.overrideWith((ref) async => throw StateError('no db')),
        ],
        child: const CaquApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ErrorState), findsOneWidget);
    expect(find.text('Penyimpanan tidak bisa dibuka.'), findsOneWidget);
    expect(
      find.text('Coba lagi'),
      findsOneWidget,
      reason:
          'a failure the user cannot act on is the same as a splash that never leaves',
    );
  });
}
