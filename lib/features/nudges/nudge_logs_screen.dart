import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/formatters.dart';
import '../../data/models/nudge_log.dart';

class NudgeLogsScreen extends StatelessWidget {
  const NudgeLogsScreen({super.key, this.showAppBar = true});

  final bool showAppBar;

  @override
  Widget build(BuildContext context) {
    final body = const NudgeLogsList();
    if (!showAppBar) {
      return body;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Nudge history')),
      body: body,
    );
  }
}

class NudgeLogsList extends StatelessWidget {
  const NudgeLogsList({super.key, this.padding = const EdgeInsets.all(16)});

  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final bootstrap = AppScope.of(context);

    return StreamBuilder<List<NudgeLog>>(
      stream: bootstrap.nudgeLogsRepository.watchLogs(bootstrap.userId),
      builder: (context, snapshot) {
        final logs = snapshot.data ?? [];
        if (logs.isEmpty) {
          return const Center(child: Text('No nudges logged yet.'));
        }
        return ListView.separated(
          padding: padding,
          itemBuilder: (context, index) {
            final log = logs[index];
            return Card(
              child: ListTile(
                leading: CircleAvatar(
                  child: Icon(_iconForType(log.type), size: 18),
                ),
                title: Text(log.title.isEmpty ? _labelForType(log.type) : log.title),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _labelForType(log.type),
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(log.message),
                    const SizedBox(height: 4),
                    Text(
                      formatTimestamp(log.createdAt),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
                trailing: log.amount == null
                    ? null
                    : Text(formatCurrency(log.amount!)),
              ),
            );
          },
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemCount: logs.length,
        );
      },
    );
  }

  IconData _iconForType(NudgeType type) {
    switch (type) {
      case NudgeType.budgetWarning:
        return Icons.account_balance_wallet_outlined;
      case NudgeType.microSpend:
        return Icons.local_cafe_outlined;
      case NudgeType.duplicate:
        return Icons.copy_all_outlined;
      case NudgeType.bigPayment:
        return Icons.payments_outlined;
      case NudgeType.ghostMoney:
        return Icons.waves_outlined;
      case NudgeType.spendingWrapped:
        return Icons.auto_awesome_outlined;
      case NudgeType.manualCheckIn:
        return Icons.sticky_note_2_outlined;
      case NudgeType.generic:
        return Icons.lightbulb_outline;
    }
  }

  String _labelForType(NudgeType type) {
    switch (type) {
      case NudgeType.budgetWarning:
        return 'Budget check-in';
      case NudgeType.microSpend:
        return 'Micro spend pattern';
      case NudgeType.duplicate:
        return 'Duplicate payment check';
      case NudgeType.bigPayment:
        return 'Large payment reflection';
      case NudgeType.ghostMoney:
        return 'Ghost money reminder';
      case NudgeType.spendingWrapped:
        return 'Spending wrapped';
      case NudgeType.manualCheckIn:
        return 'Manual check-in';
      case NudgeType.generic:
        return 'Gentle nudge';
    }
  }
}
