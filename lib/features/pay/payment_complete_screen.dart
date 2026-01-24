import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/formatters.dart';
import '../../data/models/budget_config.dart';
import '../../data/models/nudge_log.dart';
import '../../data/models/spend_category.dart';
import '../../data/models/spend_transaction.dart';

class PaymentCompleteScreen extends StatefulWidget {
  const PaymentCompleteScreen({
    super.key,
    required this.transaction,
    required this.category,
  });

  final SpendTransaction transaction;
  final SpendCategory category;

  @override
  State<PaymentCompleteScreen> createState() => _PaymentCompleteScreenState();
}

class _PaymentCompleteScreenState extends State<PaymentCompleteScreen> {
  bool _loggedBudgetWarning = false;

  @override
  Widget build(BuildContext context) {
    final bootstrap = AppScope.of(context);
    return StreamBuilder<BudgetConfig>(
      stream: bootstrap.budgetsRepository.watchBudget(bootstrap.userId),
      builder: (context, budgetSnapshot) {
        final budget = budgetSnapshot.data;
        return StreamBuilder<List<SpendTransaction>>(
          stream: bootstrap.transactionsRepository.watchTransactions(
            bootstrap.userId,
          ),
          builder: (context, transactionSnapshot) {
            final transactions = transactionSnapshot.data ?? [];
            final budgetStatus = _budgetStatus(transactions, budget);
            if (budgetStatus.exceeded && !_loggedBudgetWarning) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                _recordBudgetWarning(budgetStatus);
              });
            }

            return Scaffold(
              appBar: AppBar(title: const Text('Logged')),
              body: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formatCurrency(widget.transaction.amount),
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(widget.transaction.merchantName,
                        style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 12),
                    Text('Category: ${widget.category.label}'),
                    const SizedBox(height: 20),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          'Logged with calm. No judgments, just awareness.',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ),
                    if (budgetStatus.exceeded) ...[
                      const SizedBox(height: 16),
                      _BudgetWarningCard(status: budgetStatus),
                    ],
                    const Spacer(),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.of(context).popUntil((route) => route.isFirst);
                        },
                        child: const Text('Done'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  _BudgetStatus _budgetStatus(
    List<SpendTransaction> transactions,
    BudgetConfig? budget,
  ) {
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month, 1);
    final monthlyTransactions = transactions
        .where((txn) =>
            txn.createdAt.isAfter(monthStart) &&
            txn.status != TransactionStatus.saved)
        .toList();
    final totalSpend = monthlyTransactions.fold<double>(
      0,
      (sum, txn) => sum + txn.amount,
    );
    final monthlyBudget = budget?.monthlyBudget ?? 0;
    final enabled = budget?.enableBudgetWarning ?? false;
    final exceeded = enabled && monthlyBudget > 0 && totalSpend > monthlyBudget;
    return _BudgetStatus(
      totalSpend: totalSpend,
      monthlyBudget: monthlyBudget,
      exceeded: exceeded,
    );
  }

  Future<void> _recordBudgetWarning(_BudgetStatus status) async {
    if (_loggedBudgetWarning || !mounted) return;
    setState(() => _loggedBudgetWarning = true);
    final bootstrap = AppScope.of(context);
    final delta = (status.totalSpend - status.monthlyBudget).clamp(0, double.infinity);
    final log = NudgeLog(
      id: '',
      userId: bootstrap.userId,
      type: NudgeType.budgetWarning,
      title: 'Budget exceeded',
      message:
          'You are ${formatCurrency(delta)} over this month’s budget. Slow is still progress.',
      amount: status.totalSpend,
      createdAt: DateTime.now(),
    );
    await bootstrap.nudgeLogsRepository.addLog(log);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Budget exceeded this month.')),
    );
  }
}

class _BudgetStatus {
  const _BudgetStatus({
    required this.totalSpend,
    required this.monthlyBudget,
    required this.exceeded,
  });

  final double totalSpend;
  final double monthlyBudget;
  final bool exceeded;
}

class _BudgetWarningCard extends StatelessWidget {
  const _BudgetWarningCard({required this.status});

  final _BudgetStatus status;

  @override
  Widget build(BuildContext context) {
    final over = status.totalSpend - status.monthlyBudget;
    return Card(
      color: Theme.of(context).colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Budget exceeded',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(
              'You’re ${formatCurrency(over)} over the monthly budget of ${formatCurrency(status.monthlyBudget)}.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}
