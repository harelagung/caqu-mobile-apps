import 'package:caqu/features/auth/data/theme_repository_shared_prefs.dart';
import 'package:caqu/features/auth/domain/theme_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  late ThemeRepositorySharedPrefs themes;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();
    themes = ThemeRepositorySharedPrefs(SharedPreferencesAsync());
  });

  group('ThemeRepositorySharedPrefs', () {
    test('choice starts at system and round-trips', () async {
      expect(await themes.readThemeChoice(), ThemeChoice.system);

      await themes.writeThemeChoice(ThemeChoice.dark);
      expect(await themes.readThemeChoice(), ThemeChoice.dark);

      await themes.writeThemeChoice(ThemeChoice.light);
      expect(await themes.readThemeChoice(), ThemeChoice.light);
    });

    test('an unrecognised stored value falls back to system', () async {
      final store = SharedPreferencesAsync();
      await store.setString(themeChoiceKey, 'amoled');
      expect(await themes.readThemeChoice(), ThemeChoice.system);
    });
  });
}
