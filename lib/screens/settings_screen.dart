// lib/screens/settings_screen.dart
//
// Profile › Settings. Home for app-wide and destructive actions that used to
// be scattered around: PIN, backup/restore (was in the drawer) and reset
// (was the floating button on Home).

import 'package:flutter/material.dart';

import '../reports/savings.dart';
import '../state/budget_state.dart';
import '../state/ledger_state.dart';
import 'backup_screen.dart';
import 'pin_setup_screen.dart';

class SettingsScreen extends StatelessWidget {
  final LedgerState ledger;
  final BudgetState budget;
  final SavingsGoal savings;

  const SettingsScreen({
    Key? key,
    required this.ledger,
    required this.budget,
    required this.savings,
  }) : super(key: key);

  void _changePin(BuildContext context) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (routeContext) => PinSetupScreen(
        isChange: true,
        onDone: () async {
          Navigator.of(routeContext).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('PIN changed')),
          );
        },
      ),
    ));
  }

  void _openBackup(BuildContext context) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => BackupScreen(
        ledger: ledger,
        budget: budget,
        savings: savings,
      ),
    ));
  }

  Future<void> _confirmReset(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final scheme = Theme.of(ctx).colorScheme;
        return AlertDialog(
          icon: Icon(Icons.delete_forever_outlined, color: scheme.error),
          title: const Text('Erase all data?'),
          content: const Text(
            'This permanently deletes every transaction, budget and savings '
            'record on this device and sets your balance to zero.\n\n'
            'Your PIN stays the same. This can\'t be undone — make a backup '
            'first if you might need the data later.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: scheme.error,
                foregroundColor: scheme.onError,
              ),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Erase everything'),
            ),
          ],
        );
      },
    );
    if (ok != true) return;
    await Future.wait([
      ledger.clearAll(),
      budget.clearAll(),
      savings.clearAll(),
    ]);
    messenger.showSnackBar(
      const SnackBar(content: Text('All data erased')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          const _SectionHeader('Security'),
          ListTile(
            leading: const Icon(Icons.lock_outline),
            title: const Text('Change PIN'),
            subtitle: const Text('The 6 digits you enter to open Ledger'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _changePin(context),
          ),
          const Divider(),
          const _SectionHeader('Data'),
          ListTile(
            leading: const Icon(Icons.backup_outlined),
            title: const Text('Backup & restore'),
            subtitle: const Text('Create or restore an encrypted backup file'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _openBackup(context),
          ),
          ListTile(
            leading: Icon(Icons.delete_forever_outlined, color: scheme.error),
            title:
                Text('Reset all data', style: TextStyle(color: scheme.error)),
            subtitle: const Text(
                'Erase transactions, budgets and savings on this device'),
            onTap: () => _confirmReset(context),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String text;
  const _SectionHeader(this.text);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        text,
        style: theme.textTheme.labelLarge
            ?.copyWith(color: theme.colorScheme.primary),
      ),
    );
  }
}
