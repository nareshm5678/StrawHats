import '../models/budget_config.dart';

abstract class BudgetRepository {
  Stream<BudgetConfig> watchBudget(String userId);

  Future<void> saveBudget(BudgetConfig config);
}
