import 'package:caqu/features/auth/presentation/auth_providers.dart';
import 'package:caqu/widgets/pin_screen_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _pinLength = 4;

enum _Stage { enter, confirm }

class CreatePinScreen extends ConsumerStatefulWidget {
  const CreatePinScreen({super.key});

  @override
  ConsumerState<CreatePinScreen> createState() => _CreatePinScreenState();
}

class _CreatePinScreenState extends ConsumerState<CreatePinScreen> {
  _Stage _stage = _Stage.enter;
  String _digits = '';
  String _firstEntry = '';
  String _error = '';
  int _errorTick = 0;

  void _onDigit(String digit) {
    if (_digits.length >= _pinLength) return;
    setState(() {
      _digits += digit;
      _error = '';
    });
  }

  void _onBackspace() => setState(() {
    if (_digits.isNotEmpty) {
      _digits = _digits.substring(0, _digits.length - 1);
    } else if (_stage == _Stage.confirm) {
      _toEnter();
    }
    _error = '';
  });

  void _toEnter() => setState(() {
    _stage = _Stage.enter;
    _digits = '';
    _firstEntry = '';
    _error = '';
  });

  Future<void> _submit() async {
    if (_stage == _Stage.enter) {
      setState(() {
        _firstEntry = _digits;
        _stage = _Stage.confirm;
        _digits = '';
      });
      return;
    }
    if (_digits != _firstEntry) {
      setState(() {
        _digits = '';
        _firstEntry = '';
        _error = 'PIN tidak cocok';
        _errorTick++;
        _stage = _Stage.enter;
      });
      return;
    }
    final result = await AsyncValue.guard(
      () => ref.read(pinRepositoryProvider).setPin(_firstEntry),
    );
    if (!mounted) return;
    if (result.hasError) {
      setState(() {
        _error = 'Gagal menyimpan PIN';
        _errorTick++;
        _digits = '';
      });
      return;
    }
    // Pushed from the Profile switch, not the root gate, so the tree under this route does not
    // swap when the PIN lands. Without this pop the user sits on a finished PIN screen.
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await ref.read(pinConfiguredProvider.notifier).refresh();
    if (!navigator.canPop()) return;
    navigator.pop();
    messenger.showSnackBar(const SnackBar(content: Text('Kunci Aplikasi aktif')));
  }

  @override
  Widget build(BuildContext context) {
    final isEnter = _stage == _Stage.enter;
    return PinScreenShell(
      subtitle: isEnter ? 'Buat PIN 4 digit' : 'Ulangi PIN',
      filledCount: _digits.length,
      errorTick: _errorTick,
      onDigit: _onDigit,
      onBackspace: _onBackspace,
      errorLine: PinErrorLine(message: _error),
      actionSlot: PinActionButton(
        label: isEnter ? 'Lanjut' : 'Selesai',
        onPressed: _digits.length == _pinLength ? _submit : null,
      ),
    );
  }
}
