// lib/reports/reports.dart
//
// Pure reporting functions over List<MoneyTransaction>.
// No Flutter imports — testable in isolation.
//
// Semantics:
//   - Daily: one calendar day, 00:00:00 .. 23:59:59
//   - Weekly: Monday .. Sunday (ISO week)
//   - Monthly: 1st .. last day of month
//
// Scope filters (weekly/monthly only):
//   - ReportScope.all          → every day in window (7 / 28-31)
//   - ReportScope.weekdaysOnly → only Mon..Fri
//   - ReportScope.weekendsOnly → only Sat, Sun

import '../models/transaction.dart';

/// Which days of the window to include in a weekly or monthly report.
enum ReportScope { all, weekdaysOnly, weekendsOnly }

/// Aggregate view of one calendar day.
class DailySummary {
  final DateTime date;
  final double income;
  final double expense;
  final int transactionCount;

  const DailySummary({
    required this.date,
    required this.income,
    required this.expense,
    required this.transactionCount,
  });

  double get net => income - expense;
}

/// One day's bucket inside a weekly or monthly report.
class DayBucket {
  final DateTime date;
  final double income;
  final double expense;

  const DayBucket({
    required this.date,
    required this.income,
    required this.expense,
  });

  double get net => income - expense;
}

/// Weekly report. `days` contains only the days matching `scope`.
class WeeklyReport {
  final DateTime weekStart;
  final ReportScope scope;
  final double totalIncome;
  final double totalExpense;
  final List<DayBucket> days;

  const WeeklyReport({
    required this.weekStart,
    required this.scope,
    required this.totalIncome,
    required this.totalExpense,
    required this.days,
  });

  double get net => totalIncome - totalExpense;
}

/// Monthly report. `days` contains only the days matching `scope`.
class MonthlyReport {
  final int year;
  final int month;
  final ReportScope scope;
  final double totalIncome;
  final double totalExpense;
  final List<DayBucket> days;

  const MonthlyReport({
    required this.year,
    required this.month,
    required this.scope,
    required this.totalIncome,
    required this.totalExpense,
    required this.days,
  });

  double get net => totalIncome - totalExpense;
}

/// Per-category totals for a date range.
class CategoryTotal {
  final String? categoryId; // null = uncategorized
  final double income;
  final double expense;

  const CategoryTotal({
    required this.categoryId,
    required this.income,
    required this.expense,
  });

  double get net => income - expense;
}

// ── helpers ─────────────────────────────────────────────────────────────

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

bool _isWeekend(DateTime d) =>
    d.weekday == DateTime.saturday || d.weekday == DateTime.sunday;

bool _matchesScope(DateTime d, ReportScope scope) {
  switch (scope) {
    case ReportScope.all:
      return true;
    case ReportScope.weekdaysOnly:
      return !_isWeekend(d);
    case ReportScope.weekendsOnly:
      return _isWeekend(d);
  }
}

// ── public API ──────────────────────────────────────────────────────────

DailySummary getDailySummary(
    List<MoneyTransaction> transactions,
    DateTime date,
    ) {
  var income = 0.0;
  var expense = 0.0;
  var count = 0;

  for (final t in transactions) {
    if (!_sameDay(t.dateTime, date)) continue;
    count++;
    if (t.isIncome) {
      income += t.amount;
    } else {
      expense += t.amount;
    }
  }

  return DailySummary(
    date: _dateOnly(date),
    income: income,
    expense: expense,
    transactionCount: count,
  );
}

WeeklyReport getWeeklyReport(
    List<MoneyTransaction> transactions,
    DateTime weekStart, {
      ReportScope scope = ReportScope.all,
    }) {
  final start = _dateOnly(weekStart);
  final days = <DayBucket>[];
  var totalIncome = 0.0;
  var totalExpense = 0.0;

  for (var i = 0; i < 7; i++) {
    final day = start.add(Duration(days: i));
    if (!_matchesScope(day, scope)) continue;

    final s = getDailySummary(transactions, day);
    days.add(DayBucket(date: day, income: s.income, expense: s.expense));
    totalIncome += s.income;
    totalExpense += s.expense;
  }

  return WeeklyReport(
    weekStart: start,
    scope: scope,
    totalIncome: totalIncome,
    totalExpense: totalExpense,
    days: days,
  );
}

MonthlyReport getMonthlyReport(
    List<MoneyTransaction> transactions,
    int year,
    int month, {
      ReportScope scope = ReportScope.all,
    }) {
  final daysInMonth = DateTime(year, month + 1, 0).day;
  final days = <DayBucket>[];
  var totalIncome = 0.0;
  var totalExpense = 0.0;

  for (var d = 1; d <= daysInMonth; d++) {
    final day = DateTime(year, month, d);
    if (!_matchesScope(day, scope)) continue;

    final s = getDailySummary(transactions, day);
    days.add(DayBucket(date: day, income: s.income, expense: s.expense));
    totalIncome += s.income;
    totalExpense += s.expense;
  }

  return MonthlyReport(
    year: year,
    month: month,
    scope: scope,
    totalIncome: totalIncome,
    totalExpense: totalExpense,
    days: days,
  );
}

/// Breakdown by category for the inclusive date range [from, to].
/// Sorted: income-positive buckets first (by income desc), then
/// expense-only buckets (by expense desc). Uncategorized (null) buckets
/// sort last within each group.
List<CategoryTotal> getCategoryBreakdown(
    List<MoneyTransaction> transactions,
    DateTime from,
    DateTime to,
    ) {
  final start = DateTime(from.year, from.month, from.day);
  final end = DateTime(to.year, to.month, to.day, 23, 59, 59);

  final incomeBy = <String?, double>{};
  final expenseBy = <String?, double>{};

  for (final t in transactions) {
    if (t.dateTime.isBefore(start) || t.dateTime.isAfter(end)) continue;
    if (t.isIncome) {
      incomeBy[t.categoryId] = (incomeBy[t.categoryId] ?? 0.0) + t.amount;
    } else {
      expenseBy[t.categoryId] = (expenseBy[t.categoryId] ?? 0.0) + t.amount;
    }
  }

  final ids = <String?>{...incomeBy.keys, ...expenseBy.keys};
  final result = ids
      .map((id) => CategoryTotal(
    categoryId: id,
    income: incomeBy[id] ?? 0.0,
    expense: expenseBy[id] ?? 0.0,
  ))
      .toList();

  result.sort((a, b) {
    final ga = a.income > 0 ? 0 : 1;
    final gb = b.income > 0 ? 0 : 1;
    if (ga != gb) return ga.compareTo(gb);

    final ua = a.categoryId == null ? 1 : 0;
    final ub = b.categoryId == null ? 1 : 0;
    if (ua != ub) return ua.compareTo(ub);

    if (ga == 0) return b.income.compareTo(a.income);
    return b.expense.compareTo(a.expense);
  });

  return result;
}

/// Wallet balance at the edges of one calendar day.
///
/// `opening` is the balance at 00:00:00 (everything before the day started);
/// `closing` is the balance at 23:59:59 (everything up to the end of the day).
class DayBalance {
  final DateTime date;
  final double opening;
  final double closing;
  final double income;
  final double expense;

  const DayBalance({
    required this.date,
    required this.opening,
    required this.closing,
    required this.income,
    required this.expense,
  });

  double get change => closing - opening;

  /// Percentage change vs. the opening balance, or null when there was no
  /// positive opening balance to compare against.
  double? get changePercent => opening > 0 ? change / opening * 100 : null;
}

/// First instant of the calendar day containing [day].
DateTime startOfDay(DateTime day) => DateTime(day.year, day.month, day.day);

/// First instant of the calendar day after [day]. Built from calendar fields
/// rather than `add(Duration(days: 1))` so DST changes can't skew it.
DateTime startOfNextDay(DateTime day) =>
    DateTime(day.year, day.month, day.day + 1);

/// Transactions that happened on [day] (00:00:00 – 23:59:59), newest first.
List<MoneyTransaction> transactionsOn(
  List<MoneyTransaction> transactions,
  DateTime day,
) {
  final start = startOfDay(day);
  final end = startOfNextDay(day);
  final result = transactions
      .where((t) => !t.dateTime.isBefore(start) && t.dateTime.isBefore(end))
      .toList();
  result.sort((a, b) => b.dateTime.compareTo(a.dateTime));
  return result;
}

/// Opening / closing balance and totals for [day].
DayBalance getDayBalance(List<MoneyTransaction> transactions, DateTime day) {
  final start = startOfDay(day);
  final end = startOfNextDay(day);
  var opening = 0.0;
  var income = 0.0;
  var expense = 0.0;

  for (final t in transactions) {
    if (!t.dateTime.isBefore(end)) continue; // after 23:59:59
    final signed = t.isIncome ? t.amount : -t.amount;
    if (t.dateTime.isBefore(start)) {
      opening += signed;
    } else if (t.isIncome) {
      income += t.amount;
    } else {
      expense += t.amount;
    }
  }

  return DayBalance(
    date: start,
    opening: opening,
    closing: opening + income - expense,
    income: income,
    expense: expense,
  );
}

/// Net movement per day for every day that has at least one transaction.
/// Keys are midnight [DateTime]s.
Map<DateTime, double> netByDay(List<MoneyTransaction> transactions) {
  final result = <DateTime, double>{};
  for (final t in transactions) {
    final key = startOfDay(t.dateTime);
    result[key] = (result[key] ?? 0.0) + (t.isIncome ? t.amount : -t.amount);
  }
  return result;
}
