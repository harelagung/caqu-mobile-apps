import 'package:caqu/design/app_colors.dart';
import 'package:caqu/design/app_theme.dart';
import 'package:caqu/widgets/empty_state.dart';
import 'package:caqu/widgets/error_state.dart';
import 'package:caqu/widgets/loading_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// T24. Home is the only screen on the peach canvas, and all three state widgets default to dark
/// so that the seven dark screens did not have to change. That makes a silent regression to
/// hardcoded dark tokens invisible everywhere except Home, on a device, in the one state that only
/// appears when a query fails. These assert the token per canvas instead.
void main() {
  Future<void> pump(WidgetTester tester, Widget child) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(),
        home: Scaffold(body: child),
      ),
    );
    await tester.pump();
  }

  group('kanvas gelap, default', () {
    testWidgets('EmptyState memakai token gelap', (tester) async {
      await pump(tester, const EmptyState(title: 'Kosong', body: 'Isi dulu'));

      expect(
        tester.widget<Text>(find.text('Kosong')).style?.color,
        AppColors.textOnDarkPrimary,
      );
      expect(
        tester.widget<Text>(find.text('Isi dulu')).style?.color,
        AppColors.textOnDarkSecondary,
      );
    });

    testWidgets('LoadingState memakai aksen gelap', (tester) async {
      await pump(tester, const LoadingState());

      final indicator = tester.widget<CircularProgressIndicator>(
        find.byType(CircularProgressIndicator),
      );
      expect(indicator.color, AppColors.peachBackground);
    });
  });

  group('kanvas peach', () {
    testWidgets('EmptyState memakai token peach, bukan yang gelap', (tester) async {
      await pump(
        tester,
        const EmptyState(title: 'Kosong', body: 'Isi dulu', canvas: StateCanvas.peach),
      );

      expect(
        tester.widget<Text>(find.text('Kosong')).style?.color,
        AppColors.textOnPeachPrimary,
      );
      expect(
        tester.widget<Text>(find.text('Isi dulu')).style?.color,
        AppColors.textOnPeachSecondary,
      );
    });

    testWidgets('LoadingState memakai aksen peach', (tester) async {
      await pump(tester, const LoadingState(canvas: StateCanvas.peach));

      final indicator = tester.widget<CircularProgressIndicator>(
        find.byType(CircularProgressIndicator),
      );
      expect(indicator.color, AppColors.textOnPeachPrimary);
    });

    testWidgets('ErrorState memakai danger peach dan aksen peach', (tester) async {
      await pump(
        tester,
        ErrorState(message: 'Gagal memuat', canvas: StateCanvas.peach, onRetry: () {}),
      );

      expect(
        tester.widget<Icon>(find.byIcon(Icons.error_outline)).color,
        AppColors.expenseOnPeach,
      );
      expect(
        tester
            .widget<TextButton>(find.byType(TextButton))
            .style
            ?.foregroundColor
            ?.resolve({}),
        AppColors.textOnPeachPrimary,
      );
    });

    testWidgets('tombol aksi EmptyState dibalik di peach', (tester) async {
      // Dark is peach-on-near-black. Mirroring it on peach is what keeps it from vanishing.
      await pump(
        tester,
        EmptyState(
          title: 'Kosong',
          body: 'Isi dulu',
          canvas: StateCanvas.peach,
          actionLabel: 'Tambah',
          onAction: () {},
        ),
      );

      final style = tester
          .widget<FilledButton>(find.byType(FilledButton))
          .style!
          .backgroundColor!
          .resolve({});
      expect(style, AppColors.textOnPeachPrimary);
    });
  });

  group('perilaku', () {
    testWidgets('ErrorState retry memanggil callback', (tester) async {
      var calls = 0;
      await pump(tester, ErrorState(message: 'Gagal memuat', onRetry: () => calls++));

      await tester.tap(find.text('Coba lagi'));
      await tester.pump();

      expect(calls, 1);
    });

    testWidgets('EmptyState tanpa aksi tidak merender tombol', (tester) async {
      await pump(
        tester,
        const EmptyState(title: 'Kosong', body: 'Tidak ada aksi di sini'),
      );

      expect(find.byType(FilledButton), findsNothing);
    });

    testWidgets('EmptyState merender ikon hanya jika diberikan', (tester) async {
      await pump(tester, const EmptyState(title: 'Kosong', body: 'Tanpa ikon'));
      expect(find.byType(Icon), findsNothing);

      await pump(
        tester,
        const EmptyState(
          title: 'Kosong',
          body: 'Dengan ikon',
          icon: Icons.receipt_long_outlined,
        ),
      );
      expect(find.byType(Icon), findsOneWidget);
    });

    testWidgets('LoadingState mengumumkan dirinya ke aksesibilitas', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(tester, const LoadingState(label: 'Memuat kategori...'));

      // Scoped to the subtree: `MaterialApp` and `Scaffold` add `Semantics` nodes of their own.
      final label = find.descendant(
        of: find.byType(LoadingState),
        matching: find.byType(Semantics),
      );
      expect(tester.getSemantics(label.first).label, 'Memuat kategori...');
      handle.dispose();
    });
  });
}
