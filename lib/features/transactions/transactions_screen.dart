import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/formatters.dart';
import '../../data/models/spend_transaction.dart';
import '../transactions/transaction_detail_sheet.dart';

class TransactionsScreen extends StatelessWidget {
  const TransactionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Activity')),
      body: const TransactionsList(),
    );
  }
}

class TransactionsList extends StatelessWidget {
  const TransactionsList({super.key, this.padding = const EdgeInsets.all(16)});

  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final bootstrap = AppScope.of(context);
    final categories = bootstrap.categoriesRepository;

    return StreamBuilder<List<SpendTransaction>>(
      stream: bootstrap.transactionsRepository.watchTransactions(
        bootstrap.userId,
      ),
      builder: (context, snapshot) {
        final transactions = snapshot.data ?? [];
        if (transactions.isEmpty) {
          return const Center(child: Text('No transactions yet.'));
        }
        return ListView.separated(
          padding: padding,
          itemBuilder: (context, index) {
            final transaction = transactions[index];
            final category = categories.byId(transaction.categoryId);
            return Card(
              child: ListTile(
                onTap: () => showTransactionDetailSheet(
                  context,
                  transaction: transaction,
                  category: category,
                ),
                title: Text(transaction.merchantName),
                subtitle: Text(
                  '${category.label} · ${formatTimestamp(transaction.createdAt)}',
                ),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(formatCurrency(transaction.amount)),
                    const SizedBox(height: 4),
                    Text(
                      transaction.status.name,
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
            );
          },
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemCount: transactions.length,
        );
      },
    );
  }
}
