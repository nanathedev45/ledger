// lib/widgets/day_picker_sheet.dart
//
// Bottom-sheet month calendar. One tap on a day picks it and closes the
// sheet. Days with transactions get a dot (green = net in, red = net out).
// Future days are disabled. Weeks start on Monday, like the weekly report.

import 'package:flutter/material.dart';

import '../utils/date_format.dart';

/// Shows the calendar and resolves to the picked day (midnight), or null.
Future<DateTime?> showDayPickerSheet(
  BuildContext context, {
  required DateTime selected,
  required Map<DateTime, double> netByDay,
}) {
  return showModalBottomSheet<DateTime>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _DayPickerSheet(selected: selected, netByDay: netByDay),
  );
}

class _DayPickerSheet extends StatefulWidget {
  final DateTime selected;
  final Map<DateTime, double> netByDay;

  const _DayPickerSheet({required this.selected, required this.netByDay});

  @override
  State<_DayPickerSheet> createState() => _DayPickerSheetState();
}

class _DayPickerSheetState extends State<_DayPickerSheet> {
  late DateTime _month = DateTime(widget.selected.year, widget.selected.month);
  late final DateTime _today = _dateOnly(DateTime.now());

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Earliest month worth showing: the first transaction's month, or a year
  /// back if there's nothing older.
  DateTime get _firstMonth {
    var first = DateTime(_today.year - 1, _today.month);
    for (final day in widget.netByDay.keys) {
      final m = DateTime(day.year, day.month);
      if (m.isBefore(first)) first = m;
    }
    final selected = DateTime(widget.selected.year, widget.selected.month);
    return selected.isBefore(first) ? selected : first;
  }

  DateTime get _lastMonth => DateTime(_today.year, _today.month);

  void _shiftMonth(int delta) {
    setState(() => _month = DateTime(_month.year, _month.month + delta));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final canGoBack = _month.isAfter(_firstMonth);
    final canGoForward = _month.isBefore(_lastMonth);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 32,
              height: 4,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: theme.colorScheme.onSurface.withOpacity(0.25),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Row(
              children: [
                IconButton(
                  tooltip: 'Previous month',
                  onPressed: canGoBack ? () => _shiftMonth(-1) : null,
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: Text(
                    formatMonthYear(_month),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  tooltip: 'Next month',
                  onPressed: canGoForward ? () => _shiftMonth(1) : null,
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: weekdayInitials
                  .map((d) => Expanded(
                        child: Text(
                          d,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.onSurface.withOpacity(0.6),
                          ),
                        ),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 4),
            GestureDetector(
              // Swipe the grid to change month.
              onHorizontalDragEnd: (details) {
                final v = details.primaryVelocity ?? 0;
                if (v > 200 && canGoBack) _shiftMonth(-1);
                if (v < -200 && canGoForward) _shiftMonth(1);
              },
              child: _MonthGrid(
                month: _month,
                today: _today,
                selected: _dateOnly(widget.selected),
                netByDay: widget.netByDay,
                onPick: (day) => Navigator.of(context).pop(day),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 16,
                    runSpacing: 4,
                    children: [
                      _LegendDot(color: Colors.green.shade600, label: 'Net in'),
                      _LegendDot(
                          color: theme.colorScheme.error, label: 'Net out'),
                    ],
                  ),
                ),
                TextButton.icon(
                  onPressed: () => Navigator.of(context).pop(_today),
                  icon: const Icon(Icons.today_outlined),
                  label: const Text('Today'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthGrid extends StatelessWidget {
  final DateTime month;
  final DateTime today;
  final DateTime selected;
  final Map<DateTime, double> netByDay;
  final ValueChanged<DateTime> onPick;

  const _MonthGrid({
    required this.month,
    required this.today,
    required this.selected,
    required this.netByDay,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final leadingBlanks = DateTime(month.year, month.month, 1).weekday - 1;
    final cells = <Widget>[
      for (var i = 0; i < leadingBlanks; i++) const SizedBox.shrink(),
      for (var d = 1; d <= daysInMonth; d++)
        _dayCell(context, DateTime(month.year, month.month, d)),
    ];
    while (cells.length % 7 != 0) {
      cells.add(const SizedBox.shrink());
    }

    final rows = <Widget>[];
    for (var i = 0; i < cells.length; i += 7) {
      rows.add(Row(
        children: cells
            .sublist(i, i + 7)
            .map((c) => Expanded(child: SizedBox(height: 48, child: c)))
            .toList(),
      ));
    }
    return Column(mainAxisSize: MainAxisSize.min, children: rows);
  }

  Widget _dayCell(BuildContext context, DateTime day) {
    final scheme = Theme.of(context).colorScheme;
    final isFuture = day.isAfter(today);
    final isSelected = day == selected;
    final isToday = day == today;
    final net = netByDay[day];

    Color textColor = scheme.onSurface;
    if (isFuture) textColor = scheme.onSurface.withOpacity(0.3);
    if (isSelected) textColor = scheme.onPrimary;

    Color? dotColor;
    if (net != null) {
      dotColor = net >= 0 ? Colors.green.shade600 : scheme.error;
      if (isSelected) dotColor = scheme.onPrimary;
    }

    return Center(
      child: Semantics(
        button: !isFuture,
        selected: isSelected,
        label: '${formatDayMedium(day)}'
            '${net != null ? ', has transactions' : ''}',
        excludeSemantics: true,
        child: InkResponse(
          onTap: isFuture ? null : () => onPick(day),
          radius: 24,
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isSelected ? scheme.primary : null,
              border: isToday && !isSelected
                  ? Border.all(color: scheme.primary, width: 1.5)
                  : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${day.day}',
                  style: TextStyle(
                    color: textColor,
                    fontWeight: isToday || isSelected ? FontWeight.w700 : null,
                  ),
                ),
                const SizedBox(height: 2),
                Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: dotColor ?? Colors.transparent,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
