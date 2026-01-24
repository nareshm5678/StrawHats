import 'package:flutter/material.dart';

import '../manual_expenses/manual_expenses_screen.dart';
import '../merchant_mappings/merchant_mappings_screen.dart';
import '../nudges/nudge_logs_screen.dart';
import '../transactions/transactions_screen.dart';

class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Activity'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Payments'),
              Tab(text: 'Manual'),
              Tab(text: 'Nudges'),
              Tab(text: 'Mappings'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            TransactionsList(),
            ManualExpensesScreen(showAppBar: false),
            NudgeLogsScreen(showAppBar: false),
            MerchantMappingsScreen(showAppBar: false),
          ],
        ),
      ),
    );
  }
}
