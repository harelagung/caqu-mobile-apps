import 'package:caqu/features/auth/domain/profile_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _userNameKey = 'user_name';
const _avatarColorKey = 'avatar_color';
const defaultAvatarColor = 0xFFEAAF7B;

class ProfileRepositorySharedPrefs implements ProfileRepository {
  ProfileRepositorySharedPrefs(this._store);

  final SharedPreferencesAsync _store;

  @override
  Future<String> readUserName() async => await _store.getString(_userNameKey) ?? '';

  @override
  Future<void> writeUserName(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      await _store.remove(_userNameKey);
    } else {
      await _store.setString(_userNameKey, trimmed);
    }
  }

  @override
  Future<int> readAvatarColor() async =>
      await _store.getInt(_avatarColorKey) ?? defaultAvatarColor;

  @override
  Future<void> writeAvatarColor(int colorValue) =>
      _store.setInt(_avatarColorKey, colorValue);

  @override
  Future<void> clearProfile() async {
    await _store.remove(_userNameKey);
    await _store.remove(_avatarColorKey);
  }
}
