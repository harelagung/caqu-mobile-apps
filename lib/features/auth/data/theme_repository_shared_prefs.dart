import 'package:caqu/features/auth/domain/theme_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

const themeChoiceKey = 'theme_choice_v1';

class ThemeRepositorySharedPrefs implements ThemeRepository {
  ThemeRepositorySharedPrefs(this._store);

  final SharedPreferencesAsync _store;

  @override
  Future<ThemeChoice> readThemeChoice() async {
    final stored = await _store.getString(themeChoiceKey);
    return ThemeChoice.values.firstWhere(
      (choice) => choice.name == stored,
      orElse: () => ThemeChoice.system,
    );
  }

  @override
  Future<void> writeThemeChoice(ThemeChoice choice) =>
      _store.setString(themeChoiceKey, choice.name);
}
