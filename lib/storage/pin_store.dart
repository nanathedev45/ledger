// lib/storage/pin_store.dart
//
// 6-digit app PIN. Only a salted PBKDF2 verifier is stored, in platform
// secure storage (Keychain / Keystore), next to the database key.
//
// Speed: the hash cost is deliberately modest. A 6-digit PIN has only a
// million combinations, so a big iteration count can't stop an offline
// attacker anyway — it would just make every unlock feel slow. The real
// protection is that the verifier lives in secure storage, plus the
// attempt lockout below. The iteration count is stored per record, so it
// can be raised later without breaking existing PINs.

import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Result of a PIN check.
class PinCheck {
  final bool ok;

  /// Set when too many wrong attempts have locked entry.
  final DateTime? lockedUntil;

  /// Wrong attempts allowed before the next lockout.
  final int attemptsLeft;

  const PinCheck({
    required this.ok,
    this.lockedUntil,
    this.attemptsLeft = PinStore.freeAttempts,
  });
}

class PinStore {
  PinStore({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  /// Shared instance, so the verifier read at launch is reused by Settings.
  static final PinStore instance = PinStore();

  static const pinLength = 6;
  static const freeAttempts = 5;
  static const _recordKey = 'ledger.pin.v1';
  static const _attemptsKey = 'ledger.pin.attempts.v1';
  static const _iterations = 5000;
  static const _baseLockout = Duration(seconds: 30);
  static const _maxLockout = Duration(hours: 1);

  final FlutterSecureStorage _storage;
  final Random _random = Random.secure();
  Future<Map<String, dynamic>?>? _record;

  Future<Map<String, dynamic>?> _loadRecord() {
    final pending = _record ??= _storage.read(key: _recordKey).then(
        (raw) => raw == null ? null : jsonDecode(raw) as Map<String, dynamic>);
    pending.catchError((Object _) {
      if (identical(_record, pending)) _record = null;
      return null;
    });
    return pending;
  }

  /// Whether a PIN has been set. Also warms the cache for [verify].
  Future<bool> hasPin() async => (await _loadRecord()) != null;

  static bool isWellFormed(String pin) =>
      pin.length == pinLength && RegExp(r'^[0-9]+$').hasMatch(pin);

  Future<void> setPin(String pin) async {
    if (!isWellFormed(pin)) {
      throw ArgumentError('PIN must be $pinLength digits.');
    }
    final salt = List<int>.generate(16, (_) => _random.nextInt(256));
    final hash = await _derive(pin, salt, _iterations);
    final record = <String, dynamic>{
      'salt': base64Encode(salt),
      'hash': base64Encode(hash),
      'iterations': _iterations,
    };
    await _storage.write(key: _recordKey, value: jsonEncode(record));
    await _storage.delete(key: _attemptsKey);
    _record = Future.value(record);
  }

  /// Removes the PIN and any lockout state.
  Future<void> clear() async {
    await _storage.delete(key: _recordKey);
    await _storage.delete(key: _attemptsKey);
    _record = Future.value(null);
  }

  /// Time until which PIN entry is locked, or null if not locked.
  Future<DateTime?> lockedUntil() async {
    final state = await _readAttempts();
    final until = state.lockedUntil;
    return until != null && until.isAfter(DateTime.now()) ? until : null;
  }

  Future<PinCheck> verify(String pin) async {
    final locked = await lockedUntil();
    if (locked != null) {
      return PinCheck(ok: false, lockedUntil: locked, attemptsLeft: 0);
    }

    final record = await _loadRecord();
    if (record == null) return const PinCheck(ok: false);

    final salt = base64Decode(record['salt'] as String);
    final expected = base64Decode(record['hash'] as String);
    final iterations = record['iterations'] as int;
    final actual = await _derive(pin, salt, iterations);

    if (_constantTimeEquals(actual, expected)) {
      await _storage.delete(key: _attemptsKey);
      return const PinCheck(ok: true);
    }

    final previous = await _readAttempts();
    final failures = previous.failures + 1;
    DateTime? until;
    if (failures >= freeAttempts) {
      // 30s after the 5th miss, then doubling: 1m, 2m, 4m … capped at 1h.
      final doublings = min(failures - freeAttempts, 10);
      var wait = _baseLockout * pow(2, doublings).toInt();
      if (wait > _maxLockout) wait = _maxLockout;
      until = DateTime.now().add(wait);
    }
    await _storage.write(
      key: _attemptsKey,
      value: jsonEncode({
        'failures': failures,
        'lockedUntil': until?.millisecondsSinceEpoch,
      }),
    );
    return PinCheck(
      ok: false,
      lockedUntil: until,
      attemptsLeft: max(0, freeAttempts - failures),
    );
  }

  Future<_Attempts> _readAttempts() async {
    final raw = await _storage.read(key: _attemptsKey);
    if (raw == null) return const _Attempts(0, null);
    final map = jsonDecode(raw) as Map<String, dynamic>;
    final until = map['lockedUntil'] as int?;
    return _Attempts(
      map['failures'] as int? ?? 0,
      until == null ? null : DateTime.fromMillisecondsSinceEpoch(until),
    );
  }

  static Future<List<int>> _derive(
    String pin,
    List<int> salt,
    int iterations,
  ) async {
    final kdf = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: iterations,
      bits: 256,
    );
    final key = await kdf.deriveKey(
      secretKey: SecretKey(utf8.encode(pin)),
      nonce: salt,
    );
    return key.extractBytes();
  }

  static bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}

class _Attempts {
  final int failures;
  final DateTime? lockedUntil;
  const _Attempts(this.failures, this.lockedUntil);
}
