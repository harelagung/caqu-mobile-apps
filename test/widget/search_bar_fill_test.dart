import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:caqu/design/app_colors.dart';
import 'package:caqu/design/app_theme.dart';
import 'package:caqu/widgets/transaction_search_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// T27. The app-wide `inputDecorationTheme` fills every field with `darkSheetElevated`. This bar
/// sits on peach and is specified white, so it has to opt out — the theme's fill otherwise paints
/// over the white container and leaves a dark bar inside a white outline. That is what shipped,
/// and 172 tests missed it because none of them looked at a rendered pixel.
void main() {
  testWidgets('the bar is a white pill, not a dark one inside a white rim', (
    tester,
  ) async {
    final boundaryKey = GlobalKey();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(),
        home: Scaffold(
          body: RepaintBoundary(
            key: boundaryKey,
            child: Center(
              child: SizedBox(
                width: 340,
                child: TransactionSearchBar(
                  controller: TextEditingController(),
                  trailing: const SizedBox.shrink(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    // Not pumpAndSettle: the TextField's cursor never stops animating, so there is no quiet frame.
    await tester.pump();

    expect(
      tester.widget<TextField>(find.byType(TextField)).decoration?.filled,
      isFalse,
      reason: 'the bar must not inherit the app-wide dark input fill',
    );

    // Read from the rendered image, not the widget tree: what shipped was correct in the tree and
    // wrong on screen. toImage needs the real event loop, so it cannot run in the fake-async zone a
    // widget test pumps in.
    final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(boundaryKey));
    late final ui.Image picture;
    late final ByteData bytes;
    await tester.runAsync(() async {
      picture = await boundary.toImage(pixelRatio: 1.0);
      bytes = (await picture.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    });

    // Sampled from the right end, past the hint text and past the leading icon, and within 6 dp of
    // the vertical centre so the 30 dp end cap is at full width. Text cannot be sampled here:
    // flutter_test draws every glyph as a solid box, so the hint covers the middle in black.
    //
    // Judged by the mode rather than by demanding every pixel be white, so a few antialiased edge
    // pixels do not fail it — but the specific bug colour appearing at all does, which is what
    // makes this a regression test and not a rendering snapshot.
    final bar = tester.getRect(find.byType(TransactionSearchBar));
    final samples = <Color>[];
    for (var x = bar.right - 28; x < bar.right - 4; x += 2) {
      for (var y = bar.center.dy - 6; y < bar.center.dy + 6; y += 2) {
        final offset = (y.floor() * picture.width + x.floor()) * 4;
        samples.add(
          Color.fromARGB(
            bytes.getUint8(offset + 3),
            bytes.getUint8(offset),
            bytes.getUint8(offset + 1),
            bytes.getUint8(offset + 2),
          ),
        );
      }
    }

    final tally = <int, int>{};
    for (final c in samples) {
      tally.update(c.toARGB32(), (n) => n + 1, ifAbsent: () => 1);
    }
    final mode = tally.entries.reduce((a, b) => a.value >= b.value ? a : b);
    final white = AppColors.searchBarSurface.toARGB32();

    expect(
      samples.where((c) => c.toARGB32() == AppColors.darkSheetElevated.toARGB32()),
      isEmpty,
      reason:
          'the app-wide input fill leaked into the bar: found '
          '${AppColors.darkSheetElevated} inside a pill specified as ${AppColors.searchBarSurface}',
    );
    expect(
      mode.key,
      white,
      reason:
          'the pill should read as white; most common of ${samples.length} sampled pixels was '
          'Color(0x${mode.key.toRadixString(16).padLeft(8, "0")}) '
          '(${mode.value} of ${samples.length})',
    );
  }, timeout: const Timeout(Duration(seconds: 60)));
}
