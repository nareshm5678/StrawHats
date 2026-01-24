import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/spend_transaction.dart';
import '../transactions_repository.dart';

class FirestoreTransactionsRepository implements TransactionsRepository {
  FirestoreTransactionsRepository(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('transactions');

  @override
  Stream<List<SpendTransaction>> watchTransactions(String userId) {
    return _collection
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map(SpendTransaction.fromDoc).toList());
  }

  @override
  Future<List<SpendTransaction>> fetchRecentByMerchant({
    required String userId,
    required String merchantKey,
    int limit = 20,
  }) async {
    final snapshot = await _collection
        .where('userId', isEqualTo: userId)
        .where('merchantKey', isEqualTo: merchantKey)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .get();
    return snapshot.docs.map(SpendTransaction.fromDoc).toList();
  }

  @override
  Future<String> addTransaction(SpendTransaction transaction) async {
    final doc = await _collection.add(transaction.toMap());
    return doc.id;
  }

  @override
  Future<void> updateTransaction(SpendTransaction transaction) async {
    await _collection
        .doc(transaction.id)
        .set(transaction.toMap(), SetOptions(merge: true));
  }
}
