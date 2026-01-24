import 'package:flutter/material.dart';
import 'package:spendception/data/repositories/categories_repository.dart';

import '../../app/app_scope.dart';
import '../../core/formatters.dart';
import '../../data/models/spend_category.dart';
import '../../data/models/spend_transaction.dart';
import '../challenges/challenges_screen.dart';
import '../reports/reports_screen.dart';

class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bootstrap = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Insights'),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: theme.colorScheme.tertiaryContainer,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.lightbulb_rounded,
                  size: 16,
                  color: theme.colorScheme.onTertiaryContainer,
                ),
                const SizedBox(width: 4),
                Text(
                  'Smart',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onTertiaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: StreamBuilder<List<SpendTransaction>>(
        stream: bootstrap.transactionsRepository.watchTransactions(
          bootstrap.userId,
        ),
        builder: (context, snapshot) {
          final transactions = snapshot.data ?? [];
          final now = DateTime.now();
          final monthStart = DateTime(now.year, now.month, 1);
          final weekStart = now.subtract(const Duration(days: 7));
          final monthTransactions = transactions
              .where((transaction) =>
                  transaction.createdAt.isAfter(monthStart) &&
                  transaction.status != TransactionStatus.saved)
              .toList();
          final weekTransactions = transactions
              .where((transaction) =>
                  transaction.createdAt.isAfter(weekStart) &&
                  transaction.status != TransactionStatus.saved)
              .toList();

          final totalMonthSpend = monthTransactions.fold<double>(
            0,
            (sum, item) => sum + item.amount,
          );

          final microSpends = monthTransactions
              .where((transaction) => transaction.amount < 100)
              .toList();

          final topCategory = _topCategory(
            monthTransactions,
            bootstrap.categoriesRepository,
          );

          final repeatMerchant = _repeatMerchant(weekTransactions);
          final categoryBreakdown = _categoryBreakdown(
            monthTransactions,
            bootstrap.categoriesRepository,
          );
          final weeklyTotals = _weeklyTotals(transactions);

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              InkWell(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const ReportsScreen(),
                    ),
                  );
                },
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        theme.colorScheme.primary.withOpacity(0.08),
                        theme.colorScheme.secondary.withOpacity(0.04),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: theme.colorScheme.outline.withOpacity(0.15),
                      width: 0.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: theme.colorScheme.shadow.withOpacity(0.06),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.analytics_rounded,
                              color: theme.colorScheme.primary,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Reports & wrapped',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  'Monthly reflections and your year story.',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color:
                                        theme.colorScheme.onSurface.withOpacity(0.7),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: theme.colorScheme.primary,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              InkWell(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const ChallengesScreen(),
                    ),
                  );
                },
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        theme.colorScheme.tertiary.withOpacity(0.08),
                        theme.colorScheme.secondary.withOpacity(0.04),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: theme.colorScheme.outline.withOpacity(0.15),
                      width: 0.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: theme.colorScheme.shadow.withOpacity(0.06),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.tertiary.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.emoji_events_rounded,
                              color: theme.colorScheme.tertiary,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Challenges',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  'Small goals that keep you steady.',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color:
                                        theme.colorScheme.onSurface.withOpacity(0.7),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: theme.colorScheme.tertiary,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              _InsightCard(
                icon: Icons.calendar_today_rounded,
                iconColor: theme.colorScheme.primary,
                title: 'This month so far',
                value: formatCurrency(totalMonthSpend),
                subtitle: 'Total spending logged in ${now.month}.',
              ),
              _CategoryBreakdownCard(
                totalSpend: totalMonthSpend,
                breakdown: categoryBreakdown,
              ),
              _WeeklyTrendCard(totals: weeklyTotals),
              _InsightCard(
                icon: Icons.category_rounded,
                iconColor: theme.colorScheme.secondary,
                title: 'Top category',
                value: topCategory,
                subtitle: 'Largest share this month.',
              ),
              _InsightCard(
                icon: Icons.coffee_rounded,
                iconColor: theme.colorScheme.tertiary,
                title: 'Micro-spends (< ₹100)',
                value:
                    '${microSpends.length} • ${formatCurrency(microSpends.fold(0, (sum, item) => sum + item.amount))}',
                subtitle: 'Small spends add up quietly.',
              ),
              _InsightCard(
                icon: Icons.repeat_rounded,
                iconColor: theme.colorScheme.outline,
                title: 'Most repeated this week',
                value: repeatMerchant,
                subtitle: 'Patterns are easiest to notice here.',
              ),
            ],
          );
        },
      ),
    );
  }

  String _topCategory(
    List<SpendTransaction> transactions,
    CategoriesRepository categories,
  ) {
    if (transactions.isEmpty) return 'No data yet';
    final totals = <String, double>{};
    for (final txn in transactions) {
      totals[txn.categoryId] = (totals[txn.categoryId] ?? 0) + txn.amount;
    }
    final top = totals.entries.reduce((a, b) => a.value > b.value ? a : b);
    return categories.byId(top.key).label;
  }

  String _repeatMerchant(List<SpendTransaction> transactions) {
    if (transactions.isEmpty) return 'No repeats yet';
    final counts = <String, int>{};
    for (final txn in transactions) {
      counts[txn.merchantName] = (counts[txn.merchantName] ?? 0) + 1;
    }
    final top = counts.entries.reduce((a, b) => a.value > b.value ? a : b);
    if (top.value < 2) return 'No repeats yet';
    return '${top.key} (${top.value}×)';
  }

  List<_CategorySlice> _categoryBreakdown(
    List<SpendTransaction> transactions,
    CategoriesRepository categories,
  ) {
    if (transactions.isEmpty) return [];
    final totals = <String, double>{};
    for (final txn in transactions) {
      totals[txn.categoryId] = (totals[txn.categoryId] ?? 0) + txn.amount;
    }
    final totalSpend = totals.values.fold<double>(0, (sum, value) => sum + value);
    final sorted = totals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return sorted.take(4).map((entry) {
      final category = categories.byId(entry.key);
      final share = totalSpend == 0 ? 0.0 : entry.value / totalSpend;
      return _CategorySlice(
        category: category,
        total: entry.value,
        share: share,
      );
    }).toList();
  }

  List<double> _weeklyTotals(List<SpendTransaction> transactions) {
    final now = DateTime.now();
    final start = now.subtract(const Duration(days: 28));
    final totals = List<double>.filled(4, 0);
    for (final txn in transactions) {
      if (txn.status == TransactionStatus.saved) continue;
      if (txn.createdAt.isBefore(start)) continue;
      final daysAgo = now.difference(txn.createdAt).inDays;
      final index = daysAgo ~/ 7;
      if (index >= 0 && index < 4) {
        totals[index] += txn.amount;
      }
    }
    return totals;
  }
}

class _CategorySlice {
  const _CategorySlice({
    required this.category,
    required this.total,
    required this.share,
  });

  final SpendCategory category;
  final double total;
  final double share;
}

class _CategoryBreakdownCard extends StatelessWidget {
  const _CategoryBreakdownCard({
    required this.totalSpend,
    required this.breakdown,
  });

  final double totalSpend;
  final List<_CategorySlice> breakdown;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (breakdown.isEmpty || totalSpend <= 0) {
      return _InsightCard(
        icon: Icons.pie_chart_rounded,
        iconColor: theme.colorScheme.outline,
        title: 'Category mix',
        value: 'No data yet',
        subtitle: 'Log a few spends to see the balance.',
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.colorScheme.outline.withOpacity(0.15),
          width: 0.5,
        ),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: theme.colorScheme.secondary.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.pie_chart_rounded,
                  size: 18,
                  color: theme.colorScheme.secondary,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Category mix',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...breakdown.map(
            (slice) => Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          slice.category.label,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Text(
                        formatCompactCurrency(slice.total),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    height: 8,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: slice.share,
                        minHeight: 8,
                        backgroundColor: theme.colorScheme.surfaceContainerHighest,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          slice.category.color,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WeeklyTrendCard extends StatelessWidget {
  const _WeeklyTrendCard({required this.totals});

  final List<double> totals;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textScale = MediaQuery.textScaleFactorOf(context);
    final maxValue = totals.isEmpty
        ? 0
        : totals.reduce((value, element) =>
            value > element ? value : element);
    if (maxValue <= 0) {
      return _InsightCard(
        icon: Icons.trending_up_rounded,
        iconColor: theme.colorScheme.outline,
        title: 'Weekly trend',
        value: 'No data yet',
        subtitle: 'Track a week of activity to see the flow.',
      );
    }

    final labels = ['W-3', 'W-2', 'W-1', 'This'];
    final values = totals.reversed.toList();
    final chartHeight = (120.0 * textScale).clamp(120.0, 190.0);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.colorScheme.outline.withOpacity(0.15),
          width: 0.5,
        ),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: theme.colorScheme.tertiary.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.trending_up_rounded,
                  size: 18,
                  color: theme.colorScheme.tertiary,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Weekly trend',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: chartHeight,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: values.asMap().entries.map((entry) {
                final value = entry.value;
                final barHeight = 10 + (value / maxValue) * 70;
                return Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Container(
                        height: barHeight,
                        width: 22,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [
                              theme.colorScheme.primary,
                              theme.colorScheme.primary.withOpacity(0.7),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: [
                            BoxShadow(
                              color: theme.colorScheme.primary.withOpacity(0.3),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        labels[entry.key],
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            formatCompactCurrency(value),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color:
                                  theme.colorScheme.onSurface.withOpacity(0.7),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _InsightCard extends StatelessWidget {
  const _InsightCard({
    required this.title,
    required this.value,
    required this.subtitle,
    this.icon,
    this.iconColor,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData? icon;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.colorScheme.outline.withOpacity(0.15),
          width: 0.5,
        ),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: (iconColor ?? theme.colorScheme.primary).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    icon,
                    size: 18,
                    color: iconColor ?? theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ] else
            Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          const SizedBox(height: 12),
          Text(
            value,
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: iconColor ?? theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withOpacity(0.7),
            ),
          ),
        ],
      ),
    );
  }
}
