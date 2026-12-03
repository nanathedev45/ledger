// lib/widgets/pin_pad.dart
//
// Six dots + a phone-style number pad. Submits automatically on the sixth
// digit (no "OK" tap needed). Hardware keyboards work too (desktop / web).

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../storage/pin_store.dart';

class PinPad extends StatefulWidget {
  /// Called with the full PIN. Return true to accept (dots stay filled),
  /// false to reject (dots shake and clear).
  final Future<bool> Function(String pin) onCompleted;

  /// Disables input, e.g. while locked out.
  final bool enabled;

  /// Optional widget for the empty bottom-left key slot.
  final Widget? bottomLeft;

  const PinPad({
    Key? key,
    required this.onCompleted,
    this.enabled = true,
    this.bottomLeft,
  }) : super(key: key);

  @override
  State<PinPad> createState() => _PinPadState();
}

class _PinPadState extends State<PinPad> with SingleTickerProviderStateMixin {
  static const _length = PinStore.pinLength;
  String _digits = '';
  bool _busy = false;
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
  );

  bool get _acceptsInput => widget.enabled && !_busy;

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  void _add(String digit) {
    if (!_acceptsInput || _digits.length >= _length) return;
    HapticFeedback.selectionClick();
    setState(() => _digits += digit);
    if (_digits.length == _length) _submit();
  }

  void _removeLast() {
    if (!_acceptsInput || _digits.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() => _digits = _digits.substring(0, _digits.length - 1));
  }

  Future<void> _submit() async {
    setState(() => _busy = true);
    var accepted = false;
    try {
      accepted = await widget.onCompleted(_digits);
    } catch (_) {
      accepted = false;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (!accepted) _digits = '';
    });
    if (!accepted) {
      HapticFeedback.heavyImpact();
      _shake.forward(from: 0);
    }
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final char = event.character;
    if (char != null && RegExp(r'^[0-9]$').hasMatch(char)) {
      _add(char);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.backspace) {
      _removeLast();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Focus(
      autofocus: true,
      onKeyEvent: _onKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _shake,
            builder: (context, child) {
              final t = _shake.value;
              final dx = math.sin(t * math.pi * 6) * 12 * (1 - t);
              return Transform.translate(offset: Offset(dx, 0), child: child);
            },
            child: Semantics(
              label: '${_digits.length} of $_length digits entered',
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(_length, (i) {
                  final filled = i < _digits.length;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 120),
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: filled ? scheme.primary : Colors.transparent,
                      border: Border.all(
                        color: filled ? scheme.primary : scheme.outline,
                        width: 2,
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
          SizedBox(
            height: 32,
            child: Center(
              child: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : null,
            ),
          ),
          for (final row in const [
            ['1', '2', '3'],
            ['4', '5', '6'],
            ['7', '8', '9'],
          ])
            Row(
              mainAxisSize: MainAxisSize.min,
              children: row.map(_digitKey).toList(),
            ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _slot(widget.bottomLeft ?? const SizedBox.shrink()),
              _digitKey('0'),
              _slot(
                IconButton(
                  tooltip: 'Delete',
                  iconSize: 28,
                  onPressed:
                      _acceptsInput && _digits.isNotEmpty ? _removeLast : null,
                  icon: const Icon(Icons.backspace_outlined),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _slot(Widget child) => SizedBox(
        width: 88,
        height: 80,
        child: Center(child: child),
      );

  Widget _digitKey(String digit) {
    final theme = Theme.of(context);
    return _slot(
      SizedBox(
        width: 72,
        height: 72,
        child: TextButton(
          onPressed: _acceptsInput ? () => _add(digit) : null,
          style: TextButton.styleFrom(
            shape: const CircleBorder(),
            backgroundColor: theme.colorScheme.primary.withOpacity(0.08),
            foregroundColor: theme.colorScheme.onSurface,
            textStyle: theme.textTheme.headlineSmall,
          ),
          child: Text(digit),
        ),
      ),
    );
  }
}
