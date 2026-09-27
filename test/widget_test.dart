import 'package:caqu/app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('CaquApp builds a MaterialApp titled Caqu', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: CaquApp()));

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.text('Caqu'), findsOneWidget);
  });
}
