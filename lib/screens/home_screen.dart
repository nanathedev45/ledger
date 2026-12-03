// lib/screens/home_screen.dart
//
// One day at a time: pick a day with the arrows, a swipe on the balance
// card, or the calendar button. The balance card shows the wallet at
// 00:00:00 vs 23:59:59 for that day; the list shows only that day's
// transactions. Reset now lives in Profile › Settings.

import 'dart:async';

import 'package:flutter/material.dart';

import '../models/category.dart';
import '../models/transaction.dart';
import '../navigation/screen_id.dart';
import '../reports/reports.dart';
import '../reports/savings.dart';
import '../state/budget_state.dart';
import '../state/ledger_state.dart';
import '../utils/date_format.dart';
import '../utils/money_colors.dart';
import '../widgets/balance_card.dart';
import '../widgets/day_picker_sheet.dart';
import '../widgets/ledger_drawer.dart';
import '../widgets/transaction_buttons.dart';
import '../widgets/transaction_tile.dart';

class HomeScreen extends StatefulWidget {
  final LedgerState ledger;
  final BudgetState budget;
  final SavingsGoal savings;

  const HomeScreen({
    Key? key,
    required this.ledger,
    required this.budget,
    required this.savings,
  }) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  DateTime _day = startOfDay(DateTime.now());
  Timer? _midnight;

  LedgerState get _ledger => widget.ledger;

  @override
  void initState() {
    super.initState();
    _scheduleMidnightRollover();
  }

  @override
  void dispose() {
    _midnight?.cancel();
    super.dispose();
  }

  /// If the app stays open past midnight, "today" moves on with the clock.
  void _scheduleMidnightRollover() {
    _midnight?.cancel();
    final now = DateTime.now();
    final next = startOfNextDay(now);
    _midnight = Timer(next.difference(now) + const Duration(seconds: 1), () {
      if (!mounted) return;
      final previousDay = startOfDay(now);
      setState(() {
        if (_day == previousDay) _day = startOfDay(DateTime.now());
      });
      _scheduleMidnightRollover();
    });
  }

  DateTime get _today => startOfDay(DateTime.now());
  bool get _isToday => _day == _today;

  void _goTo(DateTime day) {
    var target = startOfDay(day);
    if (target.isAfter(_today)) target = _today;
    if (target != _day) setState(() => _day = target);
  }

  void _shiftDay(int days) =>
      _goTo(DateTime(_day.year, _day.month, _day.day + days));

  Future<void> _openCalendar() async {
    final picked = await showDayPickerSheet(
      context,
      selected: _day,
      netByDay: netByDay(_ledger.transactions),
    );
    if (picked != null) _goTo(picked);
  }

  Future<void> _promptAmount(TransactionType type) async {
    final result = await showDialog<_AmountResult>(
      context: context,
      builder: (_) => _AmountDialog(type: type),
    );
    if (result == null) return;
    await _ledger.addTransaction(type, result.amount,
        source: result.source, categoryId: result.categoryId);
    if (!mounted) return;
    // New entries are recorded "now", so make sure they're in view.
    if (!_isToday) {
      _goTo(_today);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Saved to today')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      drawer: LedgerDrawer(
        current: ScreenId.home,
        ledger: widget.ledger,
        budget: widget.budget,
        savings: widget.savings,
      ),
      appBar: AppBar(
        title: const Text('Ledger'),
        actions: [
          if (!_isToday)
            IconButton(
              tooltip: 'Jump to today',
              icon: const Icon(Icons.today_outlined),
              onPressed: () => _goTo(_today),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Pick a day',
        onPressed: _openCalendar,
        child: const Icon(Icons.calendar_month_outlined),
      ),
      body: AnimatedBuilder(
        animation: _ledger,
        builder: (context, _) {
          final all = transactionsOn(_ledger.transactions, _day);
          final income = all.where((t) => t.isIncome).toList(growable: false);
          final expense = all.where((t) => !t.isIncome).toList(growable: false);
          final balance = getDayBalance(_ledger.transactions, _day);

          final header = GestureDetector(
            // Swipe right → previous day, swipe left → next day.
            onHorizontalDragEnd: (details) {
              final v = details.primaryVelocity ?? 0;
              if (v > 250) _shiftDay(-1);
              if (v < -250) _shiftDay(1);
            },
            child: Column(
              children: [
                _DayNavigator(
                  day: _day,
                  isToday: _isToday,
                  onPrevious: () => _shiftDay(-1),
                  onNext: _isToday ? null : () => _shiftDay(1),
                  onPick: _openCalendar,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: BalanceCard(day: balance, isToday: _isToday),
                ),
              ],
            ),
          );

          return DefaultTabController(
            length: 3,
            child: NestedScrollView(
              headerSliverBuilder: (context, _) => [
                SliverToBoxAdapter(
                  child: Column(
                    children: [
                      header,
                      const SizedBox(height: 16),
                      TransactionButtons(
                        onAdd: () => _promptAmount(TransactionType.income),
                        onDeduct: () => _promptAmount(TransactionType.expense),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _TabBarHeader(
                    color: theme.colorScheme.surface,
                    tabBar: TabBar(
                      tabs: [
                        Tab(text: 'All (${all.length})'),
                        Tab(text: 'In (${income.length})'),
                        Tab(text: 'Out (${expense.length})'),
                      ],
                    ),
                  ),
                ),
              ],
              body: TabBarView(
                children: [
                  _TransactionList(
                    items: all,
                    icon: Icons.receipt_long_outlined,
                    emptyText: _isToday
                        ? 'Nothing logged today yet.\n'
                            'Tap Add or Deduct to record money in or out.'
                        : 'No transactions on this day.',
                  ),
                  _TransactionList(
                    items: income,
                    icon: Icons.south_west,
                    emptyText: 'No money came in on this day.',
                  ),
                  _TransactionList(
                    items: expense,
                    icon: Icons.north_east,
                    emptyText: 'No money went out on this day.',
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DayNavigator extends StatelessWidget {
  final DateTime day;
  final bool isToday;
  final VoidCallback onPrevious;
  final VoidCallback? onNext;
  final VoidCallback onPick;

  const _DayNavigator({
    required this.day,
    required this.isToday,
    required this.onPrevious,
    required this.onNext,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
      child: Row(
        children: [
          IconButton.filledTonal(
            tooltip: 'Previous day',
            onPressed: onPrevious,
            icon: const Icon(Icons.chevron_left),
          ),
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onPick,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 150),
                  child: Column(
                    key: ValueKey(day),
                    children: [
                      Text(
                        relativeDayLabel(day, DateTime.now()),
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        formatDayMedium(day),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface.withOpacity(0.6),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          IconButton.filledTonal(
            tooltip: isToday ? 'Already on today' : 'Next day',
            onPressed: onNext,
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
    );
  }
}

class _TabBarHeader extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;
  final Color color;

  _TabBarHeader({required this.tabBar, required this.color});

  @override
  double get minExtent => tabBar.preferredSize.height;

  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) =>
      Material(color: color, child: tabBar);

  @override
  bool shouldRebuild(_TabBarHeader old) =>
      old.tabBar != tabBar || old.color != color;
}

class _TransactionList extends StatelessWidget {
  final List<MoneyTransaction> items;
  final String emptyText;
  final IconData icon;

  const _TransactionList({
    required this.items,
    required this.emptyText,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurface.withOpacity(0.5);
    if (items.isEmpty) {
      // A ListView (not a Center) so dragging here still scrolls the header.
      return ListView(
        padding: const EdgeInsets.fromLTRB(32, 40, 32, 96),
        children: [
          Icon(icon, size: 40, color: muted),
          const SizedBox(height: 12),
          Text(
            emptyText,
            textAlign: TextAlign.center,
            style: TextStyle(color: muted),
          ),
        ],
      );
    }
    return ListView.separated(
      // Bottom padding keeps the last row clear of the calendar button.
      padding: const EdgeInsets.only(top: 4, bottom: 96),
      itemCount: items.length,
      separatorBuilder: (_, __) => const Divider(height: 1, indent: 70),
      itemBuilder: (context, i) {
        final t = items[i];
        return TransactionTile(
          key: ValueKey(t.id),
          transaction: t,
          timeOnly: true,
        );
      },
    );
  }
}

class _AmountResult {
  final double amount;
  final String? source;
  final String categoryId;
  const _AmountResult(this.amount, this.source, this.categoryId);
}

class _AmountDialog extends StatefulWidget {
  final TransactionType type;

  const _AmountDialog({required this.type});

  @override
  State<_AmountDialog> createState() => _AmountDialogState();
}

class _AmountDialogState extends State<_AmountDialog> {
  final _amountController = TextEditingController();
  final _sourceController = TextEditingController();
  late String _categoryId;

  @override
  void initState() {
    super.initState();
    _categoryId = Categories.presetsFor(
      isIncome: widget.type == TransactionType.income,
    ).first.id;
  }

  @override
  void dispose() {
    _amountController.dispose();
    _sourceController.dispose();
    super.dispose();
  }

  String? _amountError;

  void _confirm() {
    // Accept "1,250.50" as well as "1250.50".
    final text = _amountController.text.trim().replaceAll(',', '');
    final parsed = double.tryParse(text);
    if (parsed == null || !parsed.isFinite || parsed <= 0) {
      setState(() => _amountError = 'Enter an amount greater than 0');
      return;
    }
    final source = _sourceController.text.trim();
    Navigator.of(context).pop(
      _AmountResult(parsed, source.isEmpty ? null : source, _categoryId),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isIncome = widget.type == TransactionType.income;
    final label = isIncome ? 'Add money' : 'Deduct money';
    final color = isIncome ? Colors.green.shade700 : expenseColor(context);
    final sourceLabel = isIncome ? 'Source' : 'Reason';
    final sourceHint = isIncome
        ? 'e.g. allowance, gift, stipend'
        : 'e.g. food, transport, books';

    return AlertDialog(
      icon: Icon(isIncome ? Icons.south_west : Icons.north_east, color: color),
      title: Text(label),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _amountController,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              prefixText: 'GH₵ ',
              hintText: '0.00',
              labelText: 'Amount',
              errorText: _amountError,
            ),
            onChanged: (_) {
              if (_amountError != null) setState(() => _amountError = null);
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _categoryId,
            decoration: const InputDecoration(labelText: 'Category'),
            items: Categories.presetsFor(isIncome: isIncome)
                .map((category) => DropdownMenuItem<String>(
                      value: category.id,
                      child: Text(category.label),
                    ))
                .toList(),
            onChanged: (value) {
              if (value != null) setState(() => _categoryId = value);
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _sourceController,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: '$sourceLabel (optional)',
              hintText: sourceHint,
            ),
            onSubmitted: (_) => _confirm(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: color),
          onPressed: _confirm,
          child: Text(isIncome ? 'Add' : 'Deduct'),
        ),
      ],
    );
  }
}
