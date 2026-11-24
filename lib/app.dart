import 'package:caqu/core/db/database_providers.dart';
import 'package:caqu/design/app_colors.dart';
import 'package:caqu/design/app_palette.dart';
import 'package:caqu/features/auth/domain/theme_repository.dart';
import 'package:caqu/features/auth/presentation/auth_providers.dart';
import 'package:caqu/features/auth/presentation/lock_screen.dart';
import 'package:caqu/design/app_theme.dart';
import 'package:caqu/widgets/app_shell.dart';
import 'package:caqu/widgets/error_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class CaquApp extends ConsumerStatefulWidget {
  const CaquApp({super.key});

  @override
  ConsumerState<CaquApp> createState() => _CaquAppState();
}

class _CaquAppState extends ConsumerState<CaquApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ref.read(databaseReadyProvider.future);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Locks while the app is on its way out, so the swap is done before the user comes back.
    // `resumed` deliberately does nothing: only a correct PIN unlocks.
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      ref.read(lockedProvider.notifier).lock();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final databaseReady = ref.watch(databaseReadyProvider);
    final pinConfigured = ref.watch(pinConfiguredProvider);
    final locked = ref.watch(lockedProvider);
    // Loading reads as the default: Otomatis follows the phone, so the splash matches it.
    final themeChoice =
        ref.watch(themeChoiceProvider).value ?? ThemeChoice.system;

    return MaterialApp(
      title: 'Caqu',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(Brightness.light),
      darkTheme: AppTheme.build(Brightness.dark),
      themeMode: switch (themeChoice) {
        ThemeChoice.system => ThemeMode.system,
        ThemeChoice.light => ThemeMode.light,
        ThemeChoice.dark => ThemeMode.dark,
      },
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('id')],
      home: switch ((databaseReady, pinConfigured)) {
        (AsyncData(), AsyncData(value: true)) => _ShellWithLock(locked: locked),
        (AsyncData(), AsyncData()) => const AppShell(),
        // Both failures land here. Without this the splash is the only branch left and a database
        // that will not open looks identical to one that is still opening.
        (AsyncError(), _) || (_, AsyncError()) => _StartupError(
          onRetry: () {
            ref.invalidate(pinConfiguredProvider);
            ref.invalidate(databaseReadyProvider);
          },
        ),
        _ => const _Splash(),
      },
    );
  }
}

/// The shell stays built under the lock screen: unlocking then costs a repaint, not a rebuild of
/// every provider and a lost scroll position.
class _ShellWithLock extends StatelessWidget {
  const _ShellWithLock({required this.locked});

  final bool locked;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const AppShell(),
        if (locked) const Positioned.fill(child: LockScreen()),
      ],
    );
  }
}

/// The one screen that can mean the app will not start. The splash cannot carry it: it has no
/// message and no action, and both of those are the whole point.
class _StartupError extends StatelessWidget {
  const _StartupError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: context.palette.sheet,
      child: ErrorState(
        message: 'Penyimpanan tidak bisa dibuka.',
        onRetry: onRetry,
      ),
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: AppColors.brandCanvasGradient),
      child: Center(
        child: Image.asset(
          'assets/images/logo_glyph.png',
          width: 128,
          height: 128,
        ),
      ),
    );
  }
}
