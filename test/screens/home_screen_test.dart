import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:ledger/bootstrap.dart';
import 'package:ledger/models/transaction.dart';
import 'package:ledger/reports/savings.dart';
import 'package:ledger/screens/home_screen.dart';
import 'package:ledger/screens/launch_gate.dart';
import 'package:ledger/state/budget_state.dart';
import 'package:ledger/state/ledger_state.dart';
import 'package:ledger/widgets/balance_card.dart';
import 'package:ledger/storage/ledger_database.dart';

/// Opens a throwaway encrypted DB seeded with [transactions].
Future<LedgerStores> _stores(List<MoneyTransaction> transactions) async {
  final dir = await Directory.systemTemp.createTemp('ledger-home-');
  addTearDown(() => dir.delete(recursive: true));
  final db = await LedgerDatabase.openForTesting(
    path.join(dir.path, 'ledger.db'),
    SecretKey(List<int>.filled(32, 3)),
  );
  addTearDown(db.closeForTesting);
  for (final t in transactions) {
    await db.saveTransaction(t);
  }
  final stores = LedgerStores(
    ledger: LedgerState(db),
    budget: BudgetState(db),
    savings: SavingsGoal(db),
  );
  await Future.wait(
      [stores.ledger.load(), stores.budget.load(), stores.savings.load()]);
  return stores;
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final yesterday = DateTime(now.year, now.month, now.day - 1);

  final seed = [
    MoneyTransaction(
      id: 'y1',
      type: TransactionType.income,
      amount: 100,
      dateTime: yesterday.add(const Duration(hours: 10)),
      source: 'Pocket money',
      categoryId: 'allowance',
    ),
    MoneyTransaction(
      id: 't1',
      type: TransactionType.expense,
      amount: 30,
      dateTime: today.add(const Duration(minutes: 1)),
      source: 'Lunch',
      categoryId: 'food',
    ),
  ];

  testWidgets('shows one day at a time and navigates between days',
      (tester) async {
    final stores = (await tester.runAsync(() => _stores(seed)))!;
    await tester.pumpWidget(MaterialApp(
      home: HomeScreen(
        ledger: stores.ledger,
        budget: stores.budget,
        savings: stores.savings,
      ),
    ));
    await tester.pumpAndSettle();

    // Today: only today's transaction; can't go forward.
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Lunch'), findsOneWidget);
    expect(find.text('Pocket money'), findsNothing);
    final next = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.chevron_right));
    expect(next.onPressed, isNull);

    // Reveal amounts: today opened at 100 and is now at 70.
    await tester.tap(find.byTooltip('Show amounts'));
    await tester.pump();
    expect(find.text('Balance now'), findsOneWidget);
    expect(find.text('GH₵ 100.00'), findsOneWidget); // start of day
    expect(find.text('GH₵ 70.00'), findsNWidgets(2)); // headline + "now"
    expect(find.textContaining('−GH₵ 30.00 (−30.0%)'), findsOneWidget);

    // Previous day.
    await tester.tap(find.byTooltip('Previous day'));
    await tester.pumpAndSettle();
    expect(find.text('Yesterday'), findsOneWidget);
    expect(find.text('Pocket money'), findsOneWidget);
    expect(find.text('Lunch'), findsNothing);
    expect(find.text('Balance at 23:59'), findsOneWidget);
    expect(find.text('GH₵ 0.00'), findsOneWidget); // opened empty
    expect(
        find.descendant(
            of: find.byType(BalanceCard), matching: find.text('+GH₵ 100.00')),
        findsOneWidget);

    // Calendar sheet → "Today" jumps back.
    await tester.tap(find.byTooltip('Pick a day'));
    await tester.pumpAndSettle();
    expect(find.text('Net in'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Today'));
    await tester.pumpAndSettle();
    expect(find.text('Lunch'), findsOneWidget);

    // Calendar sheet → tap yesterday's date.
    await tester.tap(find.byTooltip('Pick a day'));
    await tester.pumpAndSettle();
    if (yesterday.month != today.month) {
      await tester.tap(find.byTooltip('Previous month'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('${yesterday.day}').last);
    await tester.pumpAndSettle();
    expect(find.text('Pocket money'), findsOneWidget);
  });

  testWidgets('first launch: create PIN, confirm it, land on Home',
      (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    final stores = (await tester.runAsync(() => _stores(seed)))!;

    await tester.pumpWidget(MaterialApp(
      home: LaunchGate(
        stores: Future.value(stores),
        hasPin: Future.value(false),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Create your PIN'), findsOneWidget);

    Future<void> enter(String pin) async {
      for (final d in pin.split('')) {
        await tester.tap(find.widgetWithText(TextButton, d));
        await tester.pump();
      }
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 300)));
      await tester.pumpAndSettle();
    }

    await enter('123456'); // too easy → rejected
    expect(find.textContaining('too easy'), findsOneWidget);

    await enter('482916');
    expect(find.text('Confirm your PIN'), findsOneWidget);

    await enter('482916');
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Lunch'), findsOneWidget);
  });
}
