import 'package:caqu/features/auth/data/pin_repository_shared_prefs.dart';
import 'package:caqu/features/auth/data/profile_repository_shared_prefs.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  late SharedPreferencesAsync store;
  late PinRepositorySharedPrefs pins;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();
    store = SharedPreferencesAsync();
    pins = PinRepositorySharedPrefs(store);
  });

  group('PinRepository', () {
    test('first run is not configured', () async {
      expect(await pins.isPinConfigured(), isFalse);
    });

    test('setPin configures and stores no readable PIN', () async {
      await pins.setPin('1234');

      expect(await pins.isPinConfigured(), isTrue);
      final raw = await store.getAll();
      expect(raw.values.join(), isNot(contains('1234')));
      expect(raw.values, hasLength(2));
    });

    test('verifyPin accepts the stored PIN and rejects others', () async {
      await pins.setPin('1234');

      expect(await pins.verifyPin('1234'), isTrue);
      expect(await pins.verifyPin('1235'), isFalse);
      expect(await pins.verifyPin(''), isFalse);
    });

    test('salt is per-install, so the same PIN hashes differently', () async {
      await pins.setPin('1234');
      final first = await store.getString('pin_hash');

      await pins.setPin('1234');

      expect(await store.getString('pin_hash'), isNot(first));
      expect(await pins.verifyPin('1234'), isTrue);
    });

    test('changePin requires the current PIN', () async {
      await pins.setPin('1234');

      expect(await pins.changePin(currentPin: '9999', nextPin: '5678'), isFalse);
      expect(await pins.verifyPin('1234'), isTrue);

      expect(await pins.changePin(currentPin: '1234', nextPin: '5678'), isTrue);
      expect(await pins.verifyPin('5678'), isTrue);
      expect(await pins.verifyPin('1234'), isFalse);
    });

    test('verifyPin is false when nothing is configured', () async {
      expect(await pins.verifyPin('1234'), isFalse);
    });

    test('clearPin makes the app look like a first run again', () async {
      await pins.setPin('1234');
      await pins.clearPin();

      expect(await pins.isPinConfigured(), isFalse);
      expect(await store.getAll(), isEmpty);
    });
  });

  group('ProfileRepository', () {
    late ProfileRepositorySharedPrefs profiles;

    setUp(() {
      profiles = ProfileRepositorySharedPrefs(store);
    });

    test('name defaults to empty and trims what is written', () async {
      expect(await profiles.readUserName(), '');

      await profiles.writeUserName('  Dimas  ');

      expect(await profiles.readUserName(), 'Dimas');
    });

    test('writing a blank name removes the key', () async {
      await profiles.writeUserName('Dimas');
      await profiles.writeUserName('   ');

      expect(await profiles.readUserName(), '');
      expect(await store.getString('user_name'), isNull);
    });

    test('avatar color round-trips and has a default', () async {
      expect(await profiles.readAvatarColor(), defaultAvatarColor);

      await profiles.writeAvatarColor(0xFF7A5637);

      expect(await profiles.readAvatarColor(), 0xFF7A5637);
    });
  });
}
