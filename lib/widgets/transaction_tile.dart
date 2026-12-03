// lib/widgets/transaction_tile.dart
//
// One row in the transaction list:
//   [icon]  Lunch with friends              −GH₵ 45.00
//           Food · 13:20
// The title is the note the user typed, falling back to the category name.
// The amount sits in a Flexible + FittedBox so huge numbers shrink instead
// of overflowing.

import 'package:flutter/material.dart';

import '../models/category.dart';
import '../models/transaction.dart';
import '../utils/currency_format.dart';
import '../utils/date_format.dart';
import '../utils/money_colors.dart';
import 'category_icon.dart';

class TransactionTile extends StatelessWidget {
  final MoneyTransaction transaction;

  /// Show only the time (the list is already grouped by day).
  final bool timeOnly;

  const TransactionTile({
    Key? key,
    required this.transaction,
    this.timeOnly = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isIncome = transaction.isIncome;
    final color = isIncome ? incomeColor(context) : expenseColor(context);
    final sign = isIncome ? '+' : '−'; // U+2212 minus, not hyphen
    // ${sign} braces are required — '₵' would glue into the identifier.
    final amountText = '${sign}GH₵ ${formatAmount(transaction.amount)}';

    final category = Categories.byId(transaction.categoryId);
    final categoryLabel =
        category?.label ?? (isIncome ? 'Money in' : 'Money out');
    final note = transaction.source;
    final title = (note != null && note.isNotEmpty) ? note : categoryLabel;
    final when = timeOnly
        ? formatTime(transaction.dateTime)
        : formatDateTime(transaction.dateTime);
    final subtitle = title == categoryLabel ? when : '$categoryLabel · $when';

    return Semantics(
      label: '${isIncome ? 'Received' : 'Spent'} '
          'GH₵ ${formatAmount(transaction.amount)}, $title, $when',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: color.withOpacity(0.12),
              child: Icon(
                categoryIcon(transaction.categoryId, isIncome: isIncome),
                color: color,
                size: 20,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyLarge
                        ?.copyWith(fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.6),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Flexible(
              flex: 2,
              child: Align(
                alignment: Alignment.centerRight,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    amountText,
                    maxLines: 1,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
