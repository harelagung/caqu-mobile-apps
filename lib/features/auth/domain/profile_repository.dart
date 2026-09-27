/// Pure Dart. Shares the `SharedPreferencesAsync` instance with [PinRepository] rather than
/// opening its own — one store, two honest interfaces.
abstract interface class ProfileRepository {
  Future<String> readUserName();

  Future<void> writeUserName(String name);

  Future<int> readAvatarColor();

  Future<void> writeAvatarColor(int colorValue);

  /// Backs "Hapus Semua Data" on the profile side. Both keys in one call so a caller cannot reset
  /// the name and leave the avatar behind. The PIN is not touched; it belongs to [PinRepository].
  Future<void> clearProfile();
}
