// lib/widgets/balance_card.dart
//
// Balance for the selected day:
//   - big number  = balance at 23:59:59 (or "now" for today)
//   - comparison  = balance at 00:00:00 → end of day, with the change
//   - money in / money out for the day
// The eye button masks every amount on the card at once. Amounts sit in
// FittedBoxes so large balances shrink instead of overflowing.

import 'package:flutter/material.dart';

import '../reports/reports.dart';
import '../utils/currency_format.dart';

class BalanceCard extends StatefulWidget {
  final DayBalance day;
  final bool isToday;

  const BalanceCard({Key? key, required this.day, required this.isToday})
      : super(key: key);

  @override
  State<BalanceCard> createState() => _BalanceCardState();
}

class _BalanceCardState extends State<BalanceCard> {
  bool _obscured = true;

  String _money(double value, {bool signed = false}) {
    if (_obscured) return 'GH₵ ••••';
    final sign = value < 0 ? '−' : (signed && value > 0 ? '+' : '');
    return '${sign}GH₵ ${formatAmount(value.abs())}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final day = widget.day;
    // Strong brand colour in light mode; the softer container tone in dark
    // mode so the card doesn't glare.
    final isDark = theme.brightness == Brightness.dark;
    final cardColor = isDark ? scheme.primaryContainer : scheme.primary;
    final onCard = isDark ? scheme.onPrimaryContainer : scheme.onPrimary;
    final muted = onCard.withOpacity(0.75);

    final headline = widget.isToday ? 'Balance now' : 'Balance at 23:59';
    final endLabel = widget.isToday ? 'Now' : 'End · 23:59';

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [cardColor, Color.lerp(cardColor, Colors.black, 0.25)!]),
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 8, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  headline,
                  style: theme.textTheme.titleSmall?.copyWith(color: muted),
                ),
              ),
              IconButton(
                tooltip: _obscured ? 'Show amounts' : 'Hide amounts',
                color: onCard,
                icon: Icon(_obscured
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined),
                onPressed: () => setState(() => _obscured = !_obscured),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                _money(day.closing),
                maxLines: 1,
                style: theme.textTheme.headlineLarge?.copyWith(
                  color: onCard,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Row(
              children: [
                Expanded(
                  child: _Figure(
                    label: 'Start · 00:00',
                    value: _money(day.opening),
                    color: onCard,
                    muted: muted,
                  ),
                ),
                Icon(Icons.arrow_forward, size: 18, color: muted),
                const SizedBox(width: 12),
                Expanded(
                  child: _Figure(
                    label: endLabel,
                    value: _money(day.closing),
                    color: onCard,
                    muted: muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _changeChip(onCard, day),
                _Pill(
                  icon: Icons.south_west,
                  text: 'In ${_money(day.income)}',
                  color: onCard,
                ),
                _Pill(
                  icon: Icons.north_east,
                  text: 'Out ${_money(day.expense)}',
                  color: onCard,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _changeChip(Color color, DayBalance day) {
    final change = day.change;
    final icon = change > 0
        ? Icons.trending_up
        : (change < 0 ? Icons.trending_down : Icons.trending_flat);
    final pct = day.changePercent;
    final pctText = (!_obscured && pct != null)
        ? ' (${pct >= 0 ? '+' : '−'}${pct.abs().toStringAsFixed(1)}%)'
        : '';
    final text =
        change == 0 ? 'No change' : '${_money(change, signed: true)}$pctText';
    return _Pill(
      icon: icon,
      text: text,
      color: color,
      emphasis: true,
    );
  }
}

class _Figure extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final Color muted;

  const _Figure({
    required this.label,
    required this.value,
    required this.color,
    required this.muted,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.labelSmall?.copyWith(color: muted)),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            maxLines: 1,
            style: theme.textTheme.titleMedium
                ?.copyWith(color: color, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;
  final bool emphasis;

  const _Pill({
    required this.icon,
    required this.text,
    required this.color,
    this.emphasis = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(emphasis ? 0.22 : 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: color,
                    fontWeight: emphasis ? FontWeight.w700 : FontWeight.w500,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
