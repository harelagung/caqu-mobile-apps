import 'package:caqu/design/app_theme.dart';
import 'package:caqu/widgets/sheet_back_button.dart';
import 'package:caqu/widgets/sheet_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> pumpTitle(WidgetTester tester, {required bool centred}) {
  return tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.build(Brightness.light),
      home: SheetScreen(
        title: 'Laporan',
        leading: centred ? const SheetBackButton() : null,
        child: const SizedBox.expand(),
      ),
    ),
  );
}

void main() {
  testWidgets('centred title keeps a Material ancestor', (tester) async {
    await pumpTitle(tester, centred: true);
    expect(
      find.ancestor(of: find.text('Laporan'), matching: find.byType(Material)),
      findsWidgets,
    );
  });

  testWidgets('left title keeps a Material ancestor', (tester) async {
    await pumpTitle(tester, centred: false);
    expect(
      find.ancestor(of: find.text('Laporan'), matching: find.byType(Material)),
      findsWidgets,
    );
  });
}
