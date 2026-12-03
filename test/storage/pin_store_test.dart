import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ledger/storage/pin_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('no PIN until one is set', () async {
    final store = PinStore();
    expect(await store.hasPin(), isFalse);
    await store.setPin('482916');
    expect(await store.hasPin(), isTrue);
    // A fresh instance reads it back from secure storage.
    expect(await PinStore().hasPin(), isTrue);
  });

  test('accepts the right PIN and rejects a wrong one', () async {
    final store = PinStore();
    await store.setPin('482916');
    expect((await store.verify('482916')).ok, isTrue);
    final wrong = await store.verify('111111');
    expect(wrong.ok, isFalse);
    expect(wrong.attemptsLeft, PinStore.freeAttempts - 1);
    expect(wrong.lockedUntil, isNull);
  });

  test('locks after repeated wrong attempts, even for the right PIN',
      () async {
    final store = PinStore();
    await store.setPin('482916');
    PinCheck last = const PinCheck(ok: false);
    for (var i = 0; i < PinStore.freeAttempts; i++) {
      last = await store.verify('000001');
    }
    expect(last.lockedUntil, isNotNull);
    expect(await store.lockedUntil(), isNotNull);
    expect((await store.verify('482916')).ok, isFalse);
  });

  test('a correct PIN resets the failure count', () async {
    final store = PinStore();
    await store.setPin('482916');
    await store.verify('000001');
    await store.verify('000002');
    expect((await store.verify('482916')).ok, isTrue);
    expect((await store.verify('000003')).attemptsLeft,
        PinStore.freeAttempts - 1);
  });

  test('clear removes the PIN', () async {
    final store = PinStore();
    await store.setPin('482916');
    await store.clear();
    expect(await store.hasPin(), isFalse);
    expect(await PinStore().hasPin(), isFalse);
  });

  test('rejects malformed PINs', () async {
    expect(() => PinStore().setPin('12345'), throwsArgumentError);
    expect(() => PinStore().setPin('12a456'), throwsArgumentError);
  });
}
