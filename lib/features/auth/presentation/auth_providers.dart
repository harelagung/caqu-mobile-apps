import 'package:caqu/features/auth/data/pin_repository_shared_prefs.dart';
import 'package:caqu/features/auth/data/profile_repository_shared_prefs.dart';
import 'package:caqu/features/auth/data/theme_repository_shared_prefs.dart';
import 'package:caqu/features/auth/domain/pin_repository.dart';
import 'package:caqu/features/auth/domain/profile_repository.dart';
import 'package:caqu/features/auth/domain/theme_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final sharedPreferencesProvider = Provider<SharedPreferencesAsync>(
  (ref) => SharedPreferencesAsync(),
);

final pinRepositoryProvider = Provider<PinRepository>(
  (ref) => PinRepositorySharedPrefs(ref.watch(sharedPreferencesProvider)),
);

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => ProfileRepositorySharedPrefs(ref.watch(sharedPreferencesProvider)),
);

final pinConfiguredProvider = AsyncNotifierProvider<PinConfigured, bool>(
  PinConfigured.new,
  retry: (count, error) => null,
);

class PinConfigured extends AsyncNotifier<bool> {
  @override
  Future<bool> build() => ref.read(pinRepositoryProvider).isPinConfigured();

  Future<void> refresh() async =>
      state = await AsyncValue.guard(ref.read(pinRepositoryProvider).isPinConfigured);

  /// Turns the lock off. Deletes the hash and the salt rather than recording a "disabled" flag,
  /// so nothing is left in the store to unlock and the next read of [isPinConfigured] agrees
  /// without a second source of truth.
  Future<void> disable() async {
    final previous = state;
    state = const AsyncData(false);
    final failure = await AsyncValue.guard(ref.read(pinRepositoryProvider).clearPin);
    if (failure.hasError) {
      state = previous;
      throw failure.error!;
    }
  }
}

/// Starts locked so a cold start cannot reach the app body before the PIN is checked.
final lockedProvider = NotifierProvider<Locked, bool>(Locked.new);

class Locked extends Notifier<bool> {
  @override
  bool build() => true;

  void lock() => state = true;

  void unlock() => state = false;
}

final userNameProvider = AsyncNotifierProvider<UserName, String>(
  UserName.new,
  retry: (count, error) => null,
);

class UserName extends AsyncNotifier<String> {
  @override
  Future<String> build() => ref.read(profileRepositoryProvider).readUserName();

  Future<void> write(String name) async {
    final previous = state;
    state = AsyncData(name.trim());
    final repo = ref.read(profileRepositoryProvider);
    final failure = await AsyncValue.guard(() async {
      await repo.writeUserName(name);
    });
    if (failure.hasError) {
      state = previous;
      ref.invalidateSelf();
      throw failure.error!;
    }
    state = AsyncData(await repo.readUserName());
  }
}

final themeRepositoryProvider = Provider<ThemeRepository>(
  (ref) => ThemeRepositorySharedPrefs(ref.watch(sharedPreferencesProvider)),
);

final themeChoiceProvider = AsyncNotifierProvider<ThemeChoiceNotifier, ThemeChoice>(
  ThemeChoiceNotifier.new,
  retry: (count, error) => null,
);

class ThemeChoiceNotifier extends AsyncNotifier<ThemeChoice> {
  @override
  Future<ThemeChoice> build() => ref.read(themeRepositoryProvider).readThemeChoice();

  Future<void> write(ThemeChoice choice) async {
    final previous = state;
    state = AsyncData(choice);
    final failure = await AsyncValue.guard(
      () => ref.read(themeRepositoryProvider).writeThemeChoice(choice),
    );
    if (failure.hasError) {
      state = previous;
      ref.invalidateSelf();
      throw failure.error!;
    }
    if (ref.mounted) {
      state = AsyncData(await ref.read(themeRepositoryProvider).readThemeChoice());
    }
  }
}

final avatarColorProvider = AsyncNotifierProvider<AvatarColor, int>(
  AvatarColor.new,
  retry: (count, error) => null,
);

class AvatarColor extends AsyncNotifier<int> {
  @override
  Future<int> build() => ref.read(profileRepositoryProvider).readAvatarColor();

  Future<void> write(int colorValue) async {
    final previous = state;
    state = AsyncData(colorValue);
    final repo = ref.read(profileRepositoryProvider);
    final failure = await AsyncValue.guard(() async {
      await repo.writeAvatarColor(colorValue);
    });
    if (failure.hasError) {
      state = previous;
      ref.invalidateSelf();
      throw failure.error!;
    }
  }
}
