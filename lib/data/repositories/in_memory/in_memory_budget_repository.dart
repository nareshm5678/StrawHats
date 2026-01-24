import 'dart:async';

import '../../models/budget_config.dart';
import '../budget_repository.dart';

class InMemoryBudgetRepository implements BudgetRepository {
  InMemoryBudgetRepository({BudgetConfig? seed}) {
    _budgets = {};
    if (seed != null) {
      _budgets[seed.userId] = seed;
    }
    _controller = StreamController<Map<String, BudgetConfig>>.broadcast();
    _emit();
  }

  late Map<String, BudgetConfig> _budgets;
  late final StreamController<Map<String, BudgetConfig>> _controller;

  @override
  Stream<BudgetConfig> watchBudget(String userId) {
    return _controller.stream.map(
      (budgets) => budgets[userId] ?? BudgetConfig.defaults(userId),
    );
  }

  @override
  Future<void> saveBudget(BudgetConfig config) async {
    _budgets[config.userId] = config;
    _emit();
  }

  void _emit() {
    _controller.add(Map.unmodifiable(_budgets));
  }
}
