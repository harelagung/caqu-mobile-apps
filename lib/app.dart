import 'package:caqu/core/db/database_providers.dart';
import 'package:caqu/design/app_colors.dart';
import 'package:caqu/design/app_text_styles.dart';
import 'package:caqu/features/auth/presentation/auth_providers.dart';
import 'package:caqu/features/auth/presentation/create_pin_screen.dart';
import 'package:caqu/features/auth/presentation/lock_screen.dart';
import 'package:caqu/design/app_theme.dart';
import 'package:caqu/widgets/app_shell.dart';
import 'package:flutter/material.dart';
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
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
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

    return MaterialApp(
      title: 'Caqu',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(),
      home: switch ((databaseReady, pinConfigured)) {
        (AsyncData(), AsyncData(value: false)) => const CreatePinScreen(),
        (AsyncData(), AsyncData(value: true)) => _ShellWithLock(locked: locked),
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

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: AppColors.darkSheet,
      child: Center(
        child: Text(
          'Caqu',
          style: TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: 26,
            fontWeight: FontWeight.w700,
            color: AppColors.peachBackground,
          ),
        ),
      ),
    );
  }
}
