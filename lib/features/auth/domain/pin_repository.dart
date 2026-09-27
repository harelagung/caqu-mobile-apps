/// Pure Dart. No Flutter, no shared_preferences — see `AGENTS.md` §4.
///
/// Neither the raw PIN nor the stored hash may ever reach a log or an error message.
abstract interface class PinRepository {
  /// Distinguishes a first run from a later launch. The auth gate branches on this.
  Future<bool> isPinConfigured();

  /// Generates a fresh 16-byte salt and stores it alongside the hash.
  Future<void> setPin(String pin);

  Future<bool> verifyPin(String pin);

  /// Verifies [currentPin] before writing [nextPin]. A PIN change without the old PIN is a
  /// reset, and that belongs behind [clearPin].
  Future<bool> changePin({required String currentPin, required String nextPin});

  Future<void> clearPin();
}
