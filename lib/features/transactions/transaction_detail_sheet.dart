import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../data/models/spend_category.dart';
import '../../data/models/spend_transaction.dart';

void showTransactionDetailSheet(
  BuildContext context, {
  required SpendTransaction transaction,
  required SpendCategory category,
}) {
  showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (context) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(transaction.merchantName,
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(formatCurrency(transaction.amount),
                style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 12),
            _DetailRow(label: 'Category', value: category.label),
            _DetailRow(label: 'When', value: formatTimestamp(transaction.createdAt)),
            _DetailRow(label: 'Status', value: transaction.status.name),
            if (transaction.warning != null)
              _DetailRow(label: 'Note', value: transaction.warning!),
            if (transaction.note != null)
              _DetailRow(label: 'Intent', value: transaction.note!),
          ],
        ),
      );
    },
  );
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(
            width: 90,
            child: Text(label, style: Theme.of(context).textTheme.labelLarge),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
