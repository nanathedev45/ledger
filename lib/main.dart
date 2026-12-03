// lib/main.dart

import 'package:flutter/material.dart';

import 'app.dart';
import 'bootstrap.dart';
import 'storage/pin_store.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Kick off both slow reads before the first frame; neither blocks runApp.
  final stores = loadStores();
  final hasPin = PinStore.instance.hasPin();
  // If either fails before the first frame listens, don't report it as an
  // uncaught error — LaunchGate still receives it and shows an error screen.
  stores.ignore();
  hasPin.ignore();
  runApp(LedgerApp(stores: stores, hasPin: hasPin));
}
