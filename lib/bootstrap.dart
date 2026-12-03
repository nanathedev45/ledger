// lib/bootstrap.dart
//
// Starts loading the encrypted database the moment the app launches, so it
// runs in parallel with the PIN screen instead of after it. By the time the
// sixth digit is entered the data is usually already in memory.

import 'reports/savings.dart';
import 'state/budget_state.dart';
import 'state/ledger_state.dart';
import 'storage/ledger_database.dart';
import 'storage/database_factory_stub.dart'
    if (dart.library.io) 'storage/database_factory_io.dart'
    if (dart.library.html) 'storage/database_factory_web.dart' as platform_db;

/// The three app-lifetime state objects, fully loaded.
class LedgerStores {
  final LedgerState ledger;
  final BudgetState budget;
  final SavingsGoal savings;

  const LedgerStores({
    required this.ledger,
    required this.budget,
    required this.savings,
  });

  Future<void> clearAll() => Future.wait([
        ledger.clearAll(),
        budget.clearAll(),
        savings.clearAll(),
      ]);
}

Future<LedgerStores> loadStores() async {
  await platform_db.configureDatabaseFactory();
  final database = await LedgerDatabase.open();
  final stores = LedgerStores(
    ledger: LedgerState(database),
    budget: BudgetState(database),
    savings: SavingsGoal(database),
  );
  // All three share one decrypted snapshot (see LedgerDatabase._snapshot).
  await Future.wait([
    stores.ledger.load(),
    stores.budget.load(),
    stores.savings.load(),
  ]);
  return stores;
}
