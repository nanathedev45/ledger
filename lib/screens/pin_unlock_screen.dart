// lib/screens/pin_unlock_screen.dart
//
// Asks for the 6-digit PIN on launch. Shows remaining attempts and a live
// countdown while locked out.

import 'dart:async';

import 'package:flutter/material.dart';

import '../storage/pin_store.dart';
import '../widgets/pin_pad.dart';
import '../widgets/pin_scaffold.dart';

class PinUnlockScreen extends StatefulWidget {
  /// Called after a correct PIN. Should finish opening the app.
  final Future<void> Function() onUnlocked;

  /// Called after the user confirms wiping all data to reset the PIN.
  final Future<void> Function() onForgotPin;

  const PinUnlockScreen({
    Key? key,
    required this.onUnlocked,
    required this.onForgotPin,
  }) : super(key: key);

  @override
  State<PinUnlockScreen> createState() => _PinUnlockScreenState();
}

class _PinUnlockScreenState extends State<PinUnlockScreen> {
  final _pins = PinStore.instance;
  String? _error;
  DateTime? _lockedUntil;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _pins.lockedUntil().then((until) {
      if (mounted && until != null) _startLockout(until);
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _startLockout(DateTime until) {
    _ticker?.cancel();
    setState(() => _lockedUntil = until);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (DateTime.now().isAfter(until)) {
        _ticker?.cancel();
        setState(() {
          _lockedUntil = null;
          _error = null;
        });
      } else {
        setState(() {}); // refresh countdown
      }
    });
  }

  Future<bool> _check(String pin) async {
    final result = await _pins.verify(pin);
    if (!mounted) return result.ok;
    if (result.ok) {
      await widget.onUnlocked();
      return true;
    }
    final until = result.lockedUntil;
    if (until != null) {
      _startLockout(until);
    } else {
      setState(() {
        _error = result.attemptsLeft == 1
            ? 'Wrong PIN. 1 attempt left before a short lockout.'
            : 'Wrong PIN. ${result.attemptsLeft} attempts left.';
      });
    }
    return false;
  }

  Future<void> _forgot() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.warning_amber_rounded),
        title: const Text('Forgot your PIN?'),
        content: const Text(
          'Your PIN can\'t be recovered. To set a new one, all data on this '
          'device — transactions, budgets and savings — will be erased.\n\n'
          'If you made an encrypted backup, you can restore it afterwards '
          'from Profile › Settings.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Erase & reset'),
          ),
        ],
      ),
    );
    if (confirmed == true) await widget.onForgotPin();
  }

  String get _message {
    final until = _lockedUntil;
    if (until != null) {
      final left = until.difference(DateTime.now());
      final secs = left.inSeconds + 1;
      final text = secs >= 60 ? '${(secs / 60).ceil()} min' : '$secs s';
      return 'Too many wrong attempts.\nTry again in $text.';
    }
    return _error ?? 'Enter your 6-digit PIN';
  }

  @override
  Widget build(BuildContext context) {
    return PinScaffold(
      icon: Icons.lock_outline,
      title: 'Welcome back',
      message: _message,
      messageIsError: _error != null || _lockedUntil != null,
      pad: PinPad(
        enabled: _lockedUntil == null,
        onCompleted: _check,
      ),
      footer: TextButton(
        onPressed: _forgot,
        child: const Text('Forgot PIN?'),
      ),
    );
  }
}
