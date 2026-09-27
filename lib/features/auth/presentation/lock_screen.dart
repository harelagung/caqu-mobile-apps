import 'package:caqu/features/auth/presentation/auth_providers.dart';
import 'package:caqu/widgets/pin_screen_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _pinLength = 4;

class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  String _digits = '';
  String _error = '';
  int _errorTick = 0;

  void _onDigit(String digit) {
    if (_digits.length >= _pinLength) return;
    setState(() {
      _digits += digit;
      _error = '';
    });
    if (_digits.length == _pinLength) _submit();
  }

  void _onBackspace() => setState(() {
    _digits = _digits.isEmpty ? '' : _digits.substring(0, _digits.length - 1);
    _error = '';
  });

  Future<void> _submit() async {
    final candidate = _digits;
    final ok = await ref.read(pinRepositoryProvider).verifyPin(candidate);
    if (!mounted) return;
    if (ok) {
      setState(() => _digits = '');
      ref.read(lockedProvider.notifier).unlock();
    } else {
      setState(() {
        _digits = '';
        _error = 'PIN salah';
        _errorTick++;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PinScreenShell(
      subtitle: 'Masukkan PIN',
      filledCount: _digits.length,
      errorTick: _errorTick,
      onDigit: _onDigit,
      onBackspace: _onBackspace,
      errorLine: PinErrorLine(message: _error),
      actionSlot: const SizedBox.shrink(),
    );
  }
}
