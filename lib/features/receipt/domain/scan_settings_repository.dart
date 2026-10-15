abstract interface class ScanSettingsRepository {
  Future<String?> getToken();

  Future<void> setToken(String token);

  Future<void> clearToken();

  Future<bool> hasConsented();

  Future<void> setConsented();
}
