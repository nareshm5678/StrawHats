import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app/app_scope.dart';
import '../../core/formatters.dart';
import '../../data/models/spend_category.dart';
import '../../data/models/spending_report.dart';
import '../../data/models/spend_transaction.dart';
import '../../data/models/spending_wrapped.dart';

final _periodFormatter = DateFormat('MMM d');

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key, this.showAppBar = true});

  final bool showAppBar;

  @override
  Widget build(BuildContext context) {
    final body = ListView(
      padding: const EdgeInsets.all(20),
      children: const [
        _WeeklySnapshotSection(),
        SizedBox(height: 24),
        _AutoPaySection(),
        SizedBox(height: 24),
        _ReportsSection(),
        SizedBox(height: 24),
        _WrappedSection(),
        SizedBox(height: 24),
        _ValuablesSection(),
      ],
    );

    if (!showAppBar) {
      return body;
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Reports & wrapped')),
      body: body,
    );
  }
}

class _WeeklySnapshotSection extends StatelessWidget {
  const _WeeklySnapshotSection();

  @override
  Widget build(BuildContext context) {
    final bootstrap = AppScope.of(context);
    final categories = bootstrap.categoriesRepository;

    return StreamBuilder<List<SpendTransaction>>(
      stream: bootstrap.transactionsRepository.watchTransactions(bootstrap.userId),
      builder: (context, snapshot) {
        final transactions = snapshot.data ?? [];
        final now = DateTime.now();
        final weekStart = now.subtract(const Duration(days: 7));
        final weekTransactions = transactions
            .where((txn) =>
                txn.createdAt.isAfter(weekStart) &&
                txn.status != TransactionStatus.saved)
            .toList();
        if (weekTransactions.isEmpty) {
          return const _EmptyCard(
            title: 'Weekly snapshot',
            message: 'Log a week of activity to see this summary.',
          );
        }
        final totalSpend = weekTransactions.fold<double>(
          0,
          (sum, txn) => sum + txn.amount,
        );
        final totals = <String, double>{};
        for (final txn in weekTransactions) {
          totals[txn.categoryId] = (totals[txn.categoryId] ?? 0) + txn.amount;
        }
        final topEntry = totals.entries
            .reduce((a, b) => a.value > b.value ? a : b);
        final topCategory = categories.byId(topEntry.key);
        final microTransactions =
            weekTransactions.where((txn) => txn.amount < 100).toList();
        final periodLabel =
            '${_periodFormatter.format(weekStart)} – ${_periodFormatter.format(now)}';

        return _WeeklySnapshotContent(
          totalSpend: totalSpend,
          topCategory: topCategory,
          topEntry: topEntry,
          microTransactions: microTransactions,
          periodLabel: periodLabel,
        );
      },
    );
  }
}

class _WeeklySnapshotContent extends StatelessWidget {
  const _WeeklySnapshotContent({
    required this.totalSpend,
    required this.topCategory,
    required this.topEntry,
    required this.microTransactions,
    required this.periodLabel,
  });

  final double totalSpend;
  final SpendCategory topCategory;
  final MapEntry<String, double> topEntry;
  final List<SpendTransaction> microTransactions;
  final String periodLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle('Weekly snapshot'),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                theme.colorScheme.primary.withOpacity(0.05),
                theme.colorScheme.secondary.withOpacity(0.02),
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.date_range_rounded,
                      size: 18,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Last 7 days',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    periodLabel,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.7),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                formatCurrency(totalSpend),
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 16),
              _StatRow(
                icon: Icons.category_rounded,
                iconColor: theme.colorScheme.secondary,
                label: 'Top category',
                value:
                    '${topCategory.label} · ${formatCurrency(topEntry.value)}',
              ),
              _StatRow(
                icon: Icons.coffee_rounded,
                iconColor: theme.colorScheme.tertiary,
                label: 'Micro-spends',
                value:
                    '${microTransactions.length} • ${formatCurrency(microTransactions.fold(0, (sum, item) => sum + item.amount))}',
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AutoPaySection extends StatelessWidget {
  const _AutoPaySection();

  @override
  Widget build(BuildContext context) {
    final bootstrap = AppScope.of(context);
    return StreamBuilder<List<SpendTransaction>>(
      stream: bootstrap.transactionsRepository.watchTransactions(bootstrap.userId),
      builder: (context, snapshot) {
        final transactions = snapshot.data ?? [];
        final now = DateTime.now();
        final monthStart = DateTime(now.year, now.month, 1);
        final autopay = transactions
            .where((txn) =>
                txn.categoryId == 'subscriptions' &&
                txn.createdAt.isAfter(monthStart) &&
                txn.status != TransactionStatus.saved)
            .toList();
        if (autopay.isEmpty) {
          return const _EmptyCard(
            title: 'Auto-pay details',
            message: 'No subscription payments logged yet.',
          );
        }
        final totalSpend =
            autopay.fold<double>(0, (sum, txn) => sum + txn.amount);
        final rollups = <String, _MerchantRollup>{};
        for (final txn in autopay) {
          final existing = rollups[txn.merchantName];
          if (existing == null) {
            rollups[txn.merchantName] =
                _MerchantRollup(txn.merchantName, 1, txn.amount);
          } else {
            rollups[txn.merchantName] = existing.copyWith(
              count: existing.count + 1,
              total: existing.total + txn.amount,
            );
          }
        }
        final topMerchants = rollups.values.toList()
          ..sort((a, b) => b.total.compareTo(a.total));

        return _AutoPayContent(
          totalSpend: totalSpend,
          autopay: autopay,
          topMerchants: topMerchants,
        );
      },
    );
  }
}

class _AutoPayContent extends StatelessWidget {
  const _AutoPayContent({
    required this.totalSpend,
    required this.autopay,
    required this.topMerchants,
  });

  final double totalSpend;
  final List<SpendTransaction> autopay;
  final List<_MerchantRollup> topMerchants;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle('Auto-pay details'),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                theme.colorScheme.tertiary.withOpacity(0.05),
                theme.colorScheme.secondary.withOpacity(0.02),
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
                      Icons.autorenew_rounded,
                      size: 18,
                      color: theme.colorScheme.tertiary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Subscriptions this month',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                formatCurrency(totalSpend),
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.tertiary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${autopay.length} payments this month',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withOpacity(0.7),
                ),
              ),
              const SizedBox(height: 16),
              Text('Top subscriptions',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  )),
              const SizedBox(height: 12),
              ...topMerchants.take(3).map(
                    (rollup) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: theme.colorScheme.outline.withOpacity(0.15),
                            width: 0.5,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                rollup.merchant,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            Text(
                              '${formatCurrency(rollup.total)} · ${rollup.count}×',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ValuablesSection extends StatelessWidget {
  const _ValuablesSection();

  @override
  Widget build(BuildContext context) {
    final bootstrap = AppScope.of(context);
    return StreamBuilder<List<SpendTransaction>>(
      stream: bootstrap.transactionsRepository.watchTransactions(bootstrap.userId),
      builder: (context, snapshot) {
        final transactions = snapshot.data ?? [];
        final now = DateTime.now();
        final monthStart = DateTime(now.year, now.month, 1);
        final monthTransactions = transactions
            .where((txn) =>
                txn.createdAt.isAfter(monthStart) &&
                txn.status != TransactionStatus.saved)
            .toList();
        if (monthTransactions.isEmpty) {
          return const _EmptyCard(
            title: 'Valuables equivalence',
            message: 'Log monthly activity to see this reflection.',
          );
        }
        final totalSpend = monthTransactions.fold<double>(
          0,
          (sum, txn) => sum + txn.amount,
        );
        final equivalents = [
          const _ValuableEquivalent('Gold', '1g', 6500),
          const _ValuableEquivalent('Movie tickets', 'ticket', 350),
          const _ValuableEquivalent('Cafe latte', 'cup', 200),
        ];

        return _ValuablesContent(
          totalSpend: totalSpend,
          equivalents: equivalents,
        );
      },
    );
  }
}

class _ValuablesContent extends StatelessWidget {
  const _ValuablesContent({
    required this.totalSpend,
    required this.equivalents,
  });

  final double totalSpend;
  final List<_ValuableEquivalent> equivalents;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle('Valuables equivalence'),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                theme.colorScheme.secondary.withOpacity(0.05),
                theme.colorScheme.tertiary.withOpacity(0.02),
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
                      Icons.diamond_rounded,
                      size: 18,
                      color: theme.colorScheme.secondary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'This month could buy:',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Based on ${formatCurrency(totalSpend)} spending',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withOpacity(0.7),
                ),
              ),
              const SizedBox(height: 16),
              ...equivalents.map(
                (item) {
                  final count = totalSpend / item.unitValue;
                  final formatted = _formatEquivalentCount(count);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: theme.colorScheme.outline.withOpacity(0.15),
                          width: 0.5,
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${item.label} (${item.unitLabel})',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          Text(
                            '${formatted}×',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.secondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 8),
              Text(
                'Estimates for reflection only.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withOpacity(0.6),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _formatEquivalentCount(double value) {
    if (value >= 10) {
      return value.toStringAsFixed(0);
    }
    return value.toStringAsFixed(1);
  }
}

class _MerchantRollup {
  const _MerchantRollup(this.merchant, this.count, this.total);

  final String merchant;
  final int count;
  final double total;

  _MerchantRollup copyWith({int? count, double? total}) {
    return _MerchantRollup(
      merchant,
      count ?? this.count,
      total ?? this.total,
    );
  }
}

class _ValuableEquivalent {
  const _ValuableEquivalent(this.label, this.unitLabel, this.unitValue);

  final String label;
  final String unitLabel;
  final double unitValue;
}

class _ReportsSection extends StatelessWidget {
  const _ReportsSection();

  @override
  Widget build(BuildContext context) {
    final bootstrap = AppScope.of(context);
    final categories = bootstrap.categoriesRepository;

    return StreamBuilder<List<SpendingReport>>(
      stream: bootstrap.spendingReportsRepository.watchReports(bootstrap.userId),
      builder: (context, snapshot) {
        final reports = snapshot.data ?? [];
        if (reports.isEmpty) {
          return const _EmptyCard(
            title: 'Monthly reports',
            message: 'Reports appear once enough spending is logged.',
          );
        }
        final report = reports.first;
        final topCategory = categories.byId(report.topCategoryId);
        final periodLabel =
            '${_periodFormatter.format(report.periodStart)} – ${_periodFormatter.format(report.periodEnd)}';

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SectionTitle('Monthly reports'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Latest summary',
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                        ),
                        Text(
                          periodLabel,
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      formatCurrency(report.totalSpend),
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 12),
                    _StatRow(
                      label: 'Top category',
                      value:
                          '${topCategory.label} · ${formatCurrency(report.topCategorySpend)}',
                    ),
                    _StatRow(
                      label: 'Micro-spends',
                      value:
                          '${report.microSpendCount} • ${formatCurrency(report.microSpendTotal)}',
                    ),
                    _StatRow(
                      label: 'Repeat merchant',
                      value: report.repeatMerchantCount > 1
                          ? '${report.repeatMerchant} (${report.repeatMerchantCount}×)'
                          : 'No repeats yet',
                    ),
                    if (report.highlights.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text('Highlights',
                          style: Theme.of(context).textTheme.labelLarge),
                      const SizedBox(height: 6),
                      ...report.highlights
                          .map((line) => Text('• $line'))
                          .toList(),
                    ],
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _WrappedSection extends StatelessWidget {
  const _WrappedSection();

  @override
  Widget build(BuildContext context) {
    final bootstrap = AppScope.of(context);
    final categories = bootstrap.categoriesRepository;

    return StreamBuilder<List<SpendingWrapped>>(
      stream: bootstrap.spendingWrappedRepository.watchWrapped(bootstrap.userId),
      builder: (context, snapshot) {
        final wrappedItems = snapshot.data ?? [];
        if (wrappedItems.isEmpty) {
          return const _EmptyCard(
            title: 'Spending wrapped',
            message: 'Your year-end story will land here.',
          );
        }
        final wrapped = wrappedItems.first;
        final topCategory = categories.byId(wrapped.topCategoryId);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SectionTitle('Spending wrapped'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${wrapped.year} story',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      formatCurrency(wrapped.totalSpend),
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 12),
                    _StatRow(
                      label: 'Top category',
                      value:
                          '${topCategory.label} · ${formatCurrency(wrapped.topCategorySpend)}',
                    ),
                    _StatRow(
                      label: 'Most frequent merchant',
                      value: wrapped.mostFrequentMerchantCount > 0
                          ? '${wrapped.mostFrequentMerchant} (${wrapped.mostFrequentMerchantCount}×)'
                          : 'Not enough data yet',
                    ),
                    _StatRow(
                      label: 'Micro-spends',
                      value:
                          '${wrapped.microSpendCount} • ${formatCurrency(wrapped.microSpendTotal)}',
                    ),
                    _StatRow(
                      label: 'Splurges',
                      value:
                          '${wrapped.splurgeCount} • ${formatCurrency(wrapped.splurgeTotal)}',
                    ),
                    if (wrapped.highlights.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text('Highlights',
                          style: Theme.of(context).textTheme.labelLarge),
                      const SizedBox(height: 6),
                      ...wrapped.highlights
                          .map((line) => Text('• $line'))
                          .toList(),
                    ],
                    if (wrapped.rituals.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text('Rituals',
                          style: Theme.of(context).textTheme.labelLarge),
                      const SizedBox(height: 6),
                      ...wrapped.rituals
                          .map((line) => Text('• $line'))
                          .toList(),
                    ],
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(title, style: Theme.of(context).textTheme.titleLarge),
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({
    required this.label,
    required this.value,
    this.icon,
    this.iconColor,
  });

  final String label;
  final String value;
  final IconData? icon;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          if (icon != null) ...[
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: (iconColor ?? theme.colorScheme.primary).withOpacity(0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                size: 16,
                color: iconColor ?? theme.colorScheme.primary,
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.8),
              ),
            ),
          ),
          Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: iconColor ?? theme.colorScheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(title),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(message),
          ),
        ),
      ],
    );
  }
}
