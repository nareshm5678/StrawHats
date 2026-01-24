import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../models/spend_category.dart';

class CategoriesRepository {
  CategoriesRepository();

  final List<SpendCategory> _categories = [
    SpendCategory(
      id: 'essentials',
      label: 'Essentials',
      color: const Color(0xFFB89B7B),
      icon: Icons.receipt_long,
    ),
    SpendCategory(
      id: 'groceries',
      label: 'Groceries',
      color: const Color(0xFF93B36A),
      icon: Icons.local_grocery_store,
    ),
    SpendCategory(
      id: 'food_drink',
      label: 'Food & Drinks',
      color: const Color(0xFF9C7A63),
      icon: Icons.restaurant,
    ),
    SpendCategory(
      id: 'transport',
      label: 'Transport',
      color: const Color(0xFF7A8C99),
      icon: Icons.directions_car,
    ),
    SpendCategory(
      id: 'health',
      label: 'Health',
      color: const Color(0xFFB06C6C),
      icon: Icons.health_and_safety,
    ),
    SpendCategory(
      id: 'shopping',
      label: 'Shopping',
      color: const Color(0xFFB38DB0),
      icon: Icons.shopping_bag,
    ),
    SpendCategory(
      id: 'entertainment',
      label: 'Entertainment',
      color: const Color(0xFF8A7AAE),
      icon: Icons.movie,
    ),
    SpendCategory(
      id: 'subscriptions',
      label: 'Subscriptions',
      color: const Color(0xFF7C8FA3),
      icon: Icons.subscriptions,
    ),
    SpendCategory(
      id: 'education',
      label: 'Education',
      color: const Color(0xFF6B8FA4),
      icon: Icons.school,
    ),
    SpendCategory(
      id: 'gifts',
      label: 'Gifts & Care',
      color: const Color(0xFFAA7C7C),
      icon: Icons.card_giftcard,
    ),
    SpendCategory(
      id: 'travel',
      label: 'Travel',
      color: const Color(0xFF6D8F84),
      icon: Icons.flight_takeoff,
    ),
    SpendCategory(
      id: 'transfers',
      label: 'Transfers',
      color: const Color(0xFF7D9EA8),
      icon: Icons.swap_horiz,
    ),
    SpendCategory(
      id: 'other',
      label: 'Other',
      color: AppTheme.lightTheme.colorScheme.secondary,
      icon: Icons.category,
    ),
  ];

  List<SpendCategory> get categories => List.unmodifiable(_categories);

  SpendCategory byId(String id) {
    return _categories.firstWhere(
      (category) => category.id == id,
      orElse: () => _categories.last,
    );
  }
}
