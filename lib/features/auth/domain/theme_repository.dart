/// Pure Dart. The stored value is the enum name; an unrecognised stored value falls
/// back to [ThemeChoice.system] rather than failing, so a downgrade cannot brick the theme.
enum ThemeChoice { system, light, dark }

abstract class ThemeRepository {
  Future<ThemeChoice> readThemeChoice();
  Future<void> writeThemeChoice(ThemeChoice choice);
}
