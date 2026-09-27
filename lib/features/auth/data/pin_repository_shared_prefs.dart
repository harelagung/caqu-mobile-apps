import 'dart:convert';
import 'dart:math';

import 'package:caqu/features/auth/domain/pin_repository.dart';
import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _pinHashKey = 'pin_hash';
const _pinSaltKey = 'pin_salt';
const _saltBytes = 16;

class PinRepositorySharedPrefs implements PinRepository {
  PinRepositorySharedPrefs(this._store);

  final SharedPreferencesAsync _store;

  @override
  Future<bool> isPinConfigured() async =>
      (await _store.getString(_pinHashKey)) != null &&
      (await _store.getString(_pinSaltKey)) != null;

  @override
  Future<void> setPin(String pin) async {
    final salt = _newSalt();
    await _store.setString(_pinSaltKey, salt);
    await _store.setString(_pinHashKey, _hash(pin, salt));
  }

  @override
  Future<bool> verifyPin(String pin) async {
    final storedHash = await _store.getString(_pinHashKey);
    final salt = await _store.getString(_pinSaltKey);
    if (storedHash == null || salt == null) return false;
    return _hash(pin, salt) == storedHash;
  }

  @override
  Future<bool> changePin({required String currentPin, required String nextPin}) async {
    if (!await verifyPin(currentPin)) return false;
    await setPin(nextPin);
    return true;
  }

  @override
  Future<void> clearPin() async {
    await _store.remove(_pinHashKey);
    await _store.remove(_pinSaltKey);
  }

  String _newSalt() =>
      base64Encode(List<int>.generate(_saltBytes, (_) => Random.secure().nextInt(256)));

  String _hash(String pin, String salt) =>
      sha256.convert(<int>[...base64Decode(salt), ...utf8.encode(pin)]).toString();
}
