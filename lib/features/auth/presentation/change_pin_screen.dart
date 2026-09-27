import 'package:caqu/features/auth/presentation/auth_providers.dart';
import 'package:caqu/widgets/pin_screen_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _pinLength = 4;

enum _Stage { current, next, confirm }

/// Three stages in front of the write, and the old PIN is the one that gates it. A change without
/// the old PIN is a reset, and that belongs behind a different confirmation.
class ChangePinScreen extends ConsumerStatefulWidget {
  const ChangePinScreen({super.key});

  @override
  ConsumerState<ChangePinScreen> createState() => _ChangePinScreenState();
}

class _ChangePinScreenState extends ConsumerState<ChangePinScreen> {
  _Stage _stage = _Stage.current;
  String _digits = '';
  String _currentPin = '';
  String _newPin = '';
  String _error = '';
  int _errorTick = 0;

  /// One [setState] per transition, so an error and the stage it belongs to cannot land apart.
  void _goTo(_Stage stage, {String error = ''}) => setState(() {
    _stage = stage;
    _digits = '';
    _error = error;
    if (error.isNotEmpty) _errorTick++;
  });

  void _onDigit(String digit) {
    if (_digits.length >= _pinLength) return;
    setState(() {
      _digits += digit;
      _error = '';
    });
  }

  void _onBackspace() {
    if (_digits.isNotEmpty) {
      setState(() {
        _digits = _digits.substring(0, _digits.length - 1);
        _error = '';
      });
      return;
    }
    if (_stage == _Stage.confirm) {
      _goTo(_Stage.next);
    } else if (_stage == _Stage.next) {
      _goTo(_Stage.current);
    }
  }

  Future<void> _submit() async {
    if (_stage == _Stage.current) {
      await _verifyCurrent();
      return;
    }
    if (_stage == _Stage.next) {
      _newPin = _digits;
      _goTo(_Stage.confirm);
      return;
    }
    await _write();
  }

  Future<void> _verifyCurrent() async {
    final candidate = _digits;
    final result = await AsyncValue.guard(
      () => ref.read(pinRepositoryProvider).verifyPin(candidate),
    );
    if (!mounted) return;
    if (result.value != true) {
      _goTo(_Stage.current, error: result.hasError ? 'Gagal memeriksa PIN' : 'PIN salah');
      return;
    }
    _currentPin = candidate;
    _goTo(_Stage.next);
  }

  Future<void> _write() async {
    if (_digits != _newPin) {
      _newPin = '';
      _goTo(_Stage.next, error: 'PIN tidak cocok');
      return;
    }
    final changed = await AsyncValue.guard(
      () => ref
          .read(pinRepositoryProvider)
          .changePin(currentPin: _currentPin, nextPin: _newPin),
    );
    _currentPin = '';
    _newPin = '';
    if (!mounted) return;
    if (changed.value != true) {
      _goTo(
        _Stage.current,
        error: changed.hasError ? 'Gagal menyimpan PIN' : 'PIN salah',
      );
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.showSnackBar(const SnackBar(content: Text('PIN berhasil diubah')));
  }

  @override
  Widget build(BuildContext context) {
    return PinScreenShell(
      subtitle: switch (_stage) {
        _Stage.current => 'Masukkan PIN saat ini',
        _Stage.next => 'Buat PIN 4 digit baru',
        _Stage.confirm => 'Ulangi PIN baru',
      },
      filledCount: _digits.length,
      errorTick: _errorTick,
      onDigit: _onDigit,
      onBackspace: _onBackspace,
      errorLine: PinErrorLine(message: _error),
      actionSlot: PinActionButton(
        label: _stage == _Stage.confirm ? 'Simpan' : 'Lanjut',
        onPressed: _digits.length == _pinLength ? _submit : null,
      ),
    );
  }
}
