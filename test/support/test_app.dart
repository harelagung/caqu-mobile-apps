import 'package:caqu/app.dart';
import 'package:caqu/core/db/app_database.dart';
import 'package:caqu/core/db/database_providers.dart';
import 'package:caqu/core/utils/date_format.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'in_memory_db.dart';

/// 393 x 785 dp. `Pixel_3a_XL_API_35` is 1080 x 2160 at 400 dpi, which is 432 x 864 dp, so this is
/// deliberately 39 dp narrower than the device rather than a match for it. Two layout bugs that
/// this caught also reproduced on the emulator, and a viewport equal to the device's would have
/// been wider than either. It is already far narrower than the 600 dp default, which the PIN
/// keypad's action button and the form's Simpan button both fall outside of.
const _viewport = Size(1080, 2160);
const _dpr = 2.75;

/// T26 uses 1111. The hash is salted per install, so the value is not a production PIN and a
/// wrong guess cannot be masked by a cached one.
const _pin = '1111';

/// Both of these have to be in place before a widget is pumped, and neither happens on its own
/// under `flutter_test`.
Future<void> setUpWidgetTest() async {
  // `intl` throws on the first DateFormat with a named locale. `main` awaits this; nothing in
  // flutter_test does, and the transaction form renders a date unconditionally.
  await ensureDateFormatting();
  // SharedPreferencesAsync refuses to construct without a platform instance, and the plugin
  // registrant does not run here. setMockInitialValues only populates the legacy store, so it
  // cannot stand in for this.
  SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();
}

/// Pumps the real `CaquApp` over a fresh in-memory database. Returns the database so a test can
/// read back what the widgets wrote.
Future<AppDatabase> pumpCaquApp(WidgetTester tester) async {
  tester.view.physicalSize = _viewport;
  tester.view.devicePixelRatio = _dpr;
  addTearDown(tester.view.reset);

  final appDatabase = await tester.runAsync(
    () => openTestDatabaseWithoutSamples(factory: databaseFactoryFfiNoIsolate),
  );
  if (appDatabase == null) {
    throw StateError('runAsync returned before the in-memory database was open');
  }
  // `appDatabaseProvider`, not the repository providers: CaquApp gates its entire tree on
  // `databaseReadyProvider`, which reads this one. Override a repository instead and the real
  // sqflite plugin is still what opens the database, that read resolves to an AsyncError, and the
  // app sits on its splash with no error anywhere in the test output. Overriding here reaches all
  // four repositories, because each one is `XRepositorySqflite(ref.watch(appDatabaseProvider))`.
  addTearDown(appDatabase.close);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [appDatabaseProvider.overrideWithValue(appDatabase)],
      child: const CaquApp(),
    ),
  );
  await tester.pumpAndSettle();
  return appDatabase;
}

/// First run is two screens, not one: enter, confirm, then unlock. Only the create screen has
/// buttons — the lock screen submits itself on the fourth digit and shows `SizedBox.shrink()`.
Future<void> setUpPinAndUnlock(WidgetTester tester) async {
  for (final stage in const ['Lanjut', 'Selesai']) {
    await _tapDigits(tester, _pin);
    await tester.tap(find.text(stage));
    await tester.pumpAndSettle();
  }
  await _tapDigits(tester, _pin);
  await tester.pumpAndSettle();
}

Future<void> _tapDigits(WidgetTester tester, String digits) async {
  for (final digit in digits.split('')) {
    await tester.tap(find.widgetWithText(InkWell, digit));
    await tester.pump();
  }
}

/// Bounded frames instead of `pumpAndSettle`. The save handler swaps its button label for a
/// `CircularProgressIndicator` — an animation that never ends — and invalidates the list
/// providers without awaiting them, so there is no quiet frame for `pumpAndSettle` to stop on.
Future<void> pumpUntil(
  WidgetTester tester,
  bool Function() done, {
  int maxFrames = 60,
}) async {
  for (var frame = 0; frame < maxFrames; frame++) {
    if (done()) return;
    await tester.pump(const Duration(milliseconds: 50));
  }
}
