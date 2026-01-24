import 'dart:async';

import 'package:uuid/uuid.dart';

import '../../models/manual_expense.dart';
import '../manual_expenses_repository.dart';

class InMemoryManualExpensesRepository implements ManualExpensesRepository {
  InMemoryManualExpensesRepository({List<ManualExpense>? seed}) {
    _expenses = [...(seed ?? [])];
    _controller = StreamController<List<ManualExpense>>.broadcast();
    _emit();
  }

  final _uuid = const Uuid();
  late final StreamController<List<ManualExpense>> _controller;
  late List<ManualExpense> _expenses;

  @override
  Stream<List<ManualExpense>> watchExpenses(String userId) {
    return _controller.stream.map(
      (expenses) => expenses.where((expense) => expense.userId == userId).toList(),
    );
  }

  @override
  Future<String> addExpense(ManualExpense expense) async {
    final id = expense.id.isEmpty ? _uuid.v4() : expense.id;
    _expenses.add(expense.copyWith(id: id));
    _emit();
    return id;
  }

  @override
  Future<void> deleteExpense(String id) async {
    _expenses.removeWhere((expense) => expense.id == id);
    _emit();
  }

  void _emit() {
    _expenses.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    _controller.add(List.unmodifiable(_expenses));
  }
}
