// lib/app.dart

import 'package:flutter/material.dart';

import 'bootstrap.dart';
import 'screens/launch_gate.dart';

/// Brand colour. Every screen takes its colours from the theme built here
/// instead of hard-coding them, so light and dark mode stay consistent.
const _seed = Color(0xFF00796B); // deep teal

ThemeData _theme(Brightness brightness) {
  final scheme = ColorScheme.fromSeed(
    seedColor: _seed,
    brightness: brightness,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    appBarTheme: AppBarTheme(
      centerTitle: false,
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      scrolledUnderElevation: 2,
    ),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}

class LedgerApp extends StatelessWidget {
  final Future<LedgerStores> stores;
  final Future<bool> hasPin;

  const LedgerApp({
    Key? key,
    required this.stores,
    required this.hasPin,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ledger',
      debugShowCheckedModeBanner: false,
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
      home: LaunchGate(stores: stores, hasPin: hasPin),
    );
  }
}
