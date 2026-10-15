import 'package:caqu/features/receipt/domain/scan_settings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

const scanDeviceTokenKey = 'scan_device_token';
const scanConsentKey = 'scan_consent_v1';

class ScanSettingsRepositorySharedPrefs implements ScanSettingsRepository {
  ScanSettingsRepositorySharedPrefs(this._store);

  final SharedPreferencesAsync _store;

  @override
  Future<String?> getToken() => _store.getString(scanDeviceTokenKey);

  @override
  Future<void> setToken(String token) => _store.setString(scanDeviceTokenKey, token);

  @override
  Future<void> clearToken() => _store.remove(scanDeviceTokenKey);

  @override
  Future<bool> hasConsented() async => (await _store.getBool(scanConsentKey)) ?? false;

  @override
  Future<void> setConsented() => _store.setBool(scanConsentKey, true);
}
