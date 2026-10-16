import 'package:caqu/design/app_colors.dart';
import 'package:caqu/design/app_theme.dart';
import 'package:caqu/widgets/confirm_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// AlertDialog replaces the ambient DefaultTextStyle over its title and content rather than
/// merging it, so a colourless style paints white on the white dialog. Presence assertions cannot
/// catch that — the text is in the tree either way — so this asserts the paint colour instead.
void main() {
  testWidgets('judul dan isi dialog memakai teks primer', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(Brightness.light),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showConfirmDialog(
              context: context,
              title: 'Kirim foto struk?',
              body: 'Isi dialog.',
              confirmLabel: 'Lanjutkan',
              destructiveColor: AppColors.brand,
            ),
            child: const Text('Buka'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();

    expect(
      tester.widget<Text>(find.text('Kirim foto struk?')).style?.color,
      AppColors.textPrimary,
    );
    expect(
      tester.widget<Text>(find.text('Isi dialog.')).style?.color,
      AppColors.textPrimary,
    );
  });
}
