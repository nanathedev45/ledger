// lib/widgets/pin_scaffold.dart
//
// Shared layout for the PIN screens: icon, title, message line, pad.

import 'package:flutter/material.dart';

class PinScaffold extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final bool messageIsError;
  final Widget pad;
  final Widget? footer;
  final PreferredSizeWidget? appBar;

  const PinScaffold({
    Key? key,
    required this.icon,
    required this.title,
    required this.message,
    required this.pad,
    this.messageIsError = false,
    this.footer,
    this.appBar,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Scaffold(
      appBar: appBar,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundColor: scheme.primaryContainer,
                  child: Icon(icon, size: 32, color: scheme.onPrimaryContainer),
                ),
                const SizedBox(height: 20),
                Text(
                  title,
                  style: theme.textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w600),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 40,
                  child: Text(
                    message,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: messageIsError
                          ? scheme.error
                          : scheme.onSurface.withOpacity(0.7),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                pad,
                if (footer != null) ...[
                  const SizedBox(height: 8),
                  footer!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
