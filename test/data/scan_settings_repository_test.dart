import 'package:caqu/features/receipt/data/scan_settings_repository_shared_prefs.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  late SharedPreferencesAsync store;
  late ScanSettingsRepositorySharedPrefs settings;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();
    store = SharedPreferencesAsync();
    settings = ScanSettingsRepositorySharedPrefs(store);
  });

  group('ScanSettingsRepositorySharedPrefs', () {
    test('token starts missing and round-trips', () async {
      expect(await settings.getToken(), isNull);

      await settings.setToken('token-1');
      expect(await settings.getToken(), 'token-1');

      await settings.clearToken();
      expect(await settings.getToken(), isNull);
    });

    test('consent starts false and is remembered', () async {
      expect(await settings.hasConsented(), isFalse);

      await settings.setConsented();
      expect(await settings.hasConsented(), isTrue);
    });
  });
}
