import 'dart:async';

import 'package:uuid/uuid.dart';

import '../../models/spend_transaction.dart';
import '../transactions_repository.dart';

class InMemoryTransactionsRepository implements TransactionsRepository {
  InMemoryTransactionsRepository({List<SpendTransaction>? seed}) {
    _transactions = [...(seed ?? [])];
    _controller = StreamController<List<SpendTransaction>>.broadcast();
    _emit();
  }

  final _uuid = const Uuid();
  late final StreamController<List<SpendTransaction>> _controller;
  late List<SpendTransaction> _transactions;

  @override
  Stream<List<SpendTransaction>> watchTransactions(String userId) {
    return _controller.stream.map(
      (transactions) => transactions
          .where((transaction) => transaction.userId == userId)
          .toList(),
    );
  }

  @override
  Future<List<SpendTransaction>> fetchRecentByMerchant({
    required String userId,
    required String merchantKey,
    int limit = 20,
  }) async {
    final filtered = _transactions
        .where((transaction) =>
            transaction.userId == userId &&
            transaction.merchantKey == merchantKey)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return filtered.take(limit).toList();
  }

  @override
  Future<String> addTransaction(SpendTransaction transaction) async {
    final id = transaction.id.isEmpty ? _uuid.v4() : transaction.id;
    _transactions.add(transaction.copyWith(id: id));
    _emit();
    return id;
  }

  @override
  Future<void> updateTransaction(SpendTransaction transaction) async {
    final index = _transactions.indexWhere((item) => item.id == transaction.id);
    if (index >= 0) {
      _transactions[index] = transaction;
    } else {
      _transactions.add(transaction);
    }
    _emit();
  }

  void _emit() {
    _transactions.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    _controller.add(List.unmodifiable(_transactions));
  }
}
