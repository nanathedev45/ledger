// lib/utils/money_colors.dart
//
// Green for money in, theme error-red for money out — with a lighter green
// in dark mode so it stays readable on dark backgrounds.

import 'package:flutter/material.dart';

Color incomeColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
        ? Colors.green.shade300
        : Colors.green.shade700;

Color expenseColor(BuildContext context) => Theme.of(context).colorScheme.error;
