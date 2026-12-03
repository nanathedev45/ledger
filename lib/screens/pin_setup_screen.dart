// lib/screens/pin_setup_screen.dart
//
// Create a PIN (first launch) or change it (Settings). Change mode asks for
// the current PIN first. Each stage gets a fresh pad via its key.

import 'package:flutter/material.dart';

import '../storage/pin_store.dart';
import '../widgets/pin_pad.dart';
import '../widgets/pin_scaffold.dart';

enum _Stage { current, create, confirm }

class PinSetupScreen extends StatefulWidget {
  /// Called once the new PIN is saved.
  final Future<void> Function() onDone;

  /// True when changing an existing PIN (verifies the current one first).
  final bool isChange;

  const PinSetupScreen({
    Key? key,
    required this.onDone,
    this.isChange = false,
  }) : super(key: key);

  @override
  State<PinSetupScreen> createState() => _PinSetupScreenState();
}

class _PinSetupScreenState extends State<PinSetupScreen> {
  final _pins = PinStore.instance;
  late _Stage _stage = widget.isChange ? _Stage.current : _Stage.create;
  String _firstEntry = '';
  String? _error;

  Future<bool> _onPin(String pin) async {
    switch (_stage) {
      case _Stage.current:
        final result = await _pins.verify(pin);
        if (!mounted) return false;
        if (!result.ok) {
          setState(() => _error = result.lockedUntil != null
              ? 'Too many wrong attempts. Try again later.'
              : 'That\'s not your current PIN.');
          return false;
        }
        setState(() {
          _stage = _Stage.create;
          _error = null;
        });
        return true;

      case _Stage.create:
        if (_isTooSimple(pin)) {
          setState(
              () => _error = 'That PIN is too easy to guess. Try another.');
          return false;
        }
        setState(() {
          _firstEntry = pin;
          _stage = _Stage.confirm;
          _error = null;
        });
        return true;

      case _Stage.confirm:
        if (pin != _firstEntry) {
          setState(() {
            _stage = _Stage.create;
            _firstEntry = '';
            _error = 'The PINs didn\'t match. Let\'s start again.';
          });
          return false;
        }
        await _pins.setPin(pin);
        await widget.onDone();
        return true;
    }
  }

  /// Rejects 000000-style repeats and 123456 / 654321 runs.
  static bool _isTooSimple(String pin) {
    if (pin.split('').toSet().length == 1) return true;
    var up = true;
    var down = true;
    for (var i = 1; i < pin.length; i++) {
      final diff = pin.codeUnitAt(i) - pin.codeUnitAt(i - 1);
      if (diff != 1) up = false;
      if (diff != -1) down = false;
    }
    return up || down;
  }

  String get _title {
    switch (_stage) {
      case _Stage.current:
        return 'Enter current PIN';
      case _Stage.create:
        return widget.isChange ? 'Choose a new PIN' : 'Create your PIN';
      case _Stage.confirm:
        return 'Confirm your PIN';
    }
  }

  String get _hint {
    switch (_stage) {
      case _Stage.current:
        return 'Confirm it\'s you before changing your PIN.';
      case _Stage.create:
        return 'You\'ll enter these 6 digits each time you open Ledger.';
      case _Stage.confirm:
        return 'Enter the same 6 digits again.';
    }
  }

  @override
  Widget build(BuildContext context) {
    return PinScaffold(
      appBar: widget.isChange ? AppBar(title: const Text('Change PIN')) : null,
      icon: _stage == _Stage.confirm
          ? Icons.verified_user_outlined
          : Icons.dialpad,
      title: _title,
      message: _error ?? _hint,
      messageIsError: _error != null,
      pad: PinPad(
        key: ValueKey(_stage),
        onCompleted: _onPin,
      ),
    );
  }
}
