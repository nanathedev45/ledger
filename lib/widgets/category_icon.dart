// lib/widgets/category_icon.dart
//
// Icon per preset category. Kept out of models/category.dart so the model
// stays free of Flutter imports.

import 'package:flutter/material.dart';

IconData categoryIcon(String? categoryId, {required bool isIncome}) {
  switch (categoryId) {
    case 'food':
      return Icons.restaurant_outlined;
    case 'transport':
      return Icons.directions_bus_outlined;
    case 'housing':
      return Icons.home_outlined;
    case 'utilities':
      return Icons.bolt_outlined;
    case 'entertainment':
      return Icons.movie_outlined;
    case 'shopping':
      return Icons.shopping_bag_outlined;
    case 'health':
      return Icons.medical_services_outlined;
    case 'education':
      return Icons.school_outlined;
    case 'salary':
      return Icons.work_outline;
    case 'gift':
      return Icons.card_giftcard_outlined;
    case 'allowance':
      return Icons.payments_outlined;
    default:
      return isIncome ? Icons.south_west : Icons.north_east;
  }
}
