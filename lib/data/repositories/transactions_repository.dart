import '../models/spend_transaction.dart';

abstract class TransactionsRepository {
  Stream<List<SpendTransaction>> watchTransactions(String userId);

  Future<List<SpendTransaction>> fetchRecentByMerchant({
    required String userId,
    required String merchantKey,
    int limit = 20,
  });

  Future<String> addTransaction(SpendTransaction transaction);

  Future<void> updateTransaction(SpendTransaction transaction);
}
