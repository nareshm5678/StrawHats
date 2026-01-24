import '../models/manual_expense.dart';

abstract class ManualExpensesRepository {
  Stream<List<ManualExpense>> watchExpenses(String userId);

  Future<String> addExpense(ManualExpense expense);

  Future<void> deleteExpense(String id);
}
