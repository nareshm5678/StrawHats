import 'package:flutter/material.dart';

import '../../core/merchant_key.dart';
import '../models/manual_expense.dart';
import '../models/merchant_mapping.dart';
import '../models/nudge_log.dart';
import '../models/spending_report.dart';
import '../models/spend_transaction.dart';
import '../models/spending_wrapped.dart';
import '../models/spending_challenge.dart';

class SampleSeed {
  static List<SpendTransaction> transactions(String userId) {
    final now = DateTime.now();
    return [
      _txn(
        userId,
        merchantName: 'Swiggy',
        amount: 240,
        createdAt: now.subtract(const Duration(hours: 3)),
        categoryId: 'food_drink',
      ),
      _txn(
        userId,
        merchantName: 'Blinkit',
        amount: 520,
        createdAt: now.subtract(const Duration(days: 1, hours: 2)),
        categoryId: 'groceries',
      ),
      _txn(
        userId,
        merchantName: 'Uber',
        amount: 180,
        createdAt: now.subtract(const Duration(days: 2, hours: 5)),
        categoryId: 'transport',
      ),
      _txn(
        userId,
        merchantName: 'Netflix',
        amount: 649,
        createdAt: now.subtract(const Duration(days: 4, hours: 6)),
        categoryId: 'subscriptions',
      ),
      _txn(
        userId,
        merchantName: 'MedPlus',
        amount: 860,
        createdAt: now.subtract(const Duration(days: 8)),
        categoryId: 'health',
      ),
      _txn(
        userId,
        merchantName: 'IKEA',
        amount: 3200,
        createdAt: now.subtract(const Duration(days: 12)),
        categoryId: 'shopping',
      ),
    ];
  }

  static List<SpendingChallenge> spendingChallenges(String userId) {
    final now = DateTime.now();
    return [
      _challenge(
        userId,
        title: 'No-spend Sundays',
        description: 'Keep Sundays free from impulse buys.',
        type: ChallengeType.noSpendDays,
        targetValue: 4,
        progressValue: 1,
        startDate: now.subtract(const Duration(days: 7)),
        endDate: now.add(const Duration(days: 21)),
      ),
      _challenge(
        userId,
        title: 'Cafe calm week',
        description: 'Cap cafe spends under ₹300 for 7 days.',
        type: ChallengeType.categoryCap,
        targetValue: 300,
        progressValue: 120,
        categoryId: 'food_drink',
        startDate: now.subtract(const Duration(days: 3)),
        endDate: now.add(const Duration(days: 4)),
      ),
    ];
  }

  static List<SpendingReport> spendingReports(String userId) {
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month, 1);
    final monthEnd = DateTime(now.year, now.month, now.day, 23, 59);
    return [
      _report(
        userId,
        periodStart: monthStart,
        periodEnd: monthEnd,
        totalSpend: 5420,
        topCategoryId: 'food_drink',
        topCategorySpend: 1820,
        microSpendCount: 7,
        microSpendTotal: 420,
        repeatMerchant: 'Swiggy',
        repeatMerchantCount: 3,
        highlights: const [
          'Weekends are your biggest spend window.',
          'Food delivery is 2.1× higher than last month.',
        ],
        updatedAt: now,
      ),
    ];
  }

  static List<SpendingWrapped> spendingWrapped(String userId) {
    final now = DateTime.now();
    return [
      _wrapped(
        userId,
        year: now.year,
        totalSpend: 62400,
        topCategoryId: 'shopping',
        topCategorySpend: 14500,
        mostFrequentMerchant: 'Swiggy',
        mostFrequentMerchantCount: 28,
        microSpendCount: 64,
        microSpendTotal: 2480,
        splurgeCount: 6,
        splurgeTotal: 12400,
        highlights: const [
          'Best month for savings: July.',
          'You cooked at home 18 more days than last year.',
        ],
        rituals: const [
          'Friday coffee ritual',
          'Mid-month grocery run',
        ],
        updatedAt: now,
      ),
    ];
  }

  static List<MerchantMapping> merchantMappings(String userId) {
    final now = DateTime.now();
    return [
      _mapping(userId, 'Swiggy', 'food_drink', now),
      _mapping(userId, 'Blinkit', 'groceries', now),
      _mapping(userId, 'Uber', 'transport', now),
      _mapping(userId, 'Netflix', 'subscriptions', now),
    ];
  }

  static List<ManualExpense> manualExpenses(String userId) {
    final now = DateTime.now();
    return [
      _manualExpense(
        userId,
        title: 'Weekend market haul',
        amount: 780,
        categoryId: 'groceries',
        createdAt: now.subtract(const Duration(days: 2)),
        note: 'Cash split with friends.',
      ),
      _manualExpense(
        userId,
        title: 'Yoga drop-in',
        amount: 350,
        categoryId: 'health',
        createdAt: now.subtract(const Duration(days: 5)),
      ),
    ];
  }

  static List<NudgeLog> nudgeLogs(String userId) {
    final now = DateTime.now();
    return [
      _nudgeLog(
        userId,
        type: NudgeType.microSpend,
        title: 'Small spends, many times',
        message: '₹50-₹100 snacks are repeating this week. Want to pause?',
        amount: 260,
        createdAt: now.subtract(const Duration(hours: 6)),
      ),
      _nudgeLog(
        userId,
        type: NudgeType.duplicate,
        title: 'Two quick payments',
        message: 'You paid the same merchant twice within 10 minutes.',
        merchantName: 'Swiggy',
        createdAt: now.subtract(const Duration(days: 1, hours: 2)),
      ),
      _nudgeLog(
        userId,
        type: NudgeType.budgetWarning,
        title: 'Monthly budget check-in',
        message: 'Spending is at 72% of the monthly budget.',
        createdAt: now.subtract(const Duration(days: 3)),
      ),
    ];
  }

  static SpendTransaction _txn(
    String userId, {
    required String merchantName,
    required double amount,
    required DateTime createdAt,
    required String categoryId,
  }) {
    return SpendTransaction(
      id: UniqueKey().toString(),
      userId: userId,
      merchantName: merchantName,
      merchantKey: normalizeMerchantKey(merchantName),
      categoryId: categoryId,
      amount: amount,
      currency: 'INR',
      status: TransactionStatus.success,
      createdAt: createdAt,
      warning: null,
      note: null,
    );
  }

  static MerchantMapping _mapping(
    String userId,
    String merchantName,
    String categoryId,
    DateTime now,
  ) {
    return MerchantMapping(
      id: UniqueKey().toString(),
      userId: userId,
      merchantKey: normalizeMerchantKey(merchantName),
      displayName: merchantName,
      categoryId: categoryId,
      updatedAt: now,
    );
  }

  static ManualExpense _manualExpense(
    String userId, {
    required String title,
    required double amount,
    required String categoryId,
    required DateTime createdAt,
    String? note,
  }) {
    return ManualExpense(
      id: UniqueKey().toString(),
      userId: userId,
      title: title,
      categoryId: categoryId,
      amount: amount,
      currency: 'INR',
      createdAt: createdAt,
      note: note,
    );
  }

  static NudgeLog _nudgeLog(
    String userId, {
    required NudgeType type,
    required String title,
    required String message,
    required DateTime createdAt,
    String? merchantName,
    String? categoryId,
    double? amount,
  }) {
    return NudgeLog(
      id: UniqueKey().toString(),
      userId: userId,
      type: type,
      title: title,
      message: message,
      merchantName: merchantName,
      categoryId: categoryId,
      amount: amount,
      createdAt: createdAt,
    );
  }

  static SpendingReport _report(
    String userId, {
    required DateTime periodStart,
    required DateTime periodEnd,
    required double totalSpend,
    required String topCategoryId,
    required double topCategorySpend,
    required int microSpendCount,
    required double microSpendTotal,
    required String repeatMerchant,
    required int repeatMerchantCount,
    required DateTime updatedAt,
    List<String> highlights = const [],
  }) {
    return SpendingReport(
      id: UniqueKey().toString(),
      userId: userId,
      periodStart: periodStart,
      periodEnd: periodEnd,
      totalSpend: totalSpend,
      topCategoryId: topCategoryId,
      topCategorySpend: topCategorySpend,
      microSpendCount: microSpendCount,
      microSpendTotal: microSpendTotal,
      repeatMerchant: repeatMerchant,
      repeatMerchantCount: repeatMerchantCount,
      highlights: highlights,
      updatedAt: updatedAt,
    );
  }

  static SpendingWrapped _wrapped(
    String userId, {
    required int year,
    required double totalSpend,
    required String topCategoryId,
    required double topCategorySpend,
    required String mostFrequentMerchant,
    required int mostFrequentMerchantCount,
    required int microSpendCount,
    required double microSpendTotal,
    required int splurgeCount,
    required double splurgeTotal,
    required DateTime updatedAt,
    List<String> highlights = const [],
    List<String> rituals = const [],
  }) {
    return SpendingWrapped(
      id: UniqueKey().toString(),
      userId: userId,
      year: year,
      totalSpend: totalSpend,
      topCategoryId: topCategoryId,
      topCategorySpend: topCategorySpend,
      mostFrequentMerchant: mostFrequentMerchant,
      mostFrequentMerchantCount: mostFrequentMerchantCount,
      microSpendCount: microSpendCount,
      microSpendTotal: microSpendTotal,
      splurgeCount: splurgeCount,
      splurgeTotal: splurgeTotal,
      highlights: highlights,
      rituals: rituals,
      updatedAt: updatedAt,
    );
  }

  static SpendingChallenge _challenge(
    String userId, {
    required String title,
    required String description,
    required ChallengeType type,
    required double targetValue,
    required double progressValue,
    required DateTime startDate,
    required DateTime endDate,
    String? categoryId,
  }) {
    return SpendingChallenge(
      id: UniqueKey().toString(),
      userId: userId,
      title: title,
      description: description,
      type: type,
      status: ChallengeStatus.active,
      targetValue: targetValue,
      progressValue: progressValue,
      startDate: startDate,
      endDate: endDate,
      createdAt: DateTime.now(),
      categoryId: categoryId,
    );
  }
}
