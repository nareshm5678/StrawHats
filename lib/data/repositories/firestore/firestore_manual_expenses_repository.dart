import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/manual_expense.dart';
import '../manual_expenses_repository.dart';

class FirestoreManualExpensesRepository implements ManualExpensesRepository {
  FirestoreManualExpensesRepository(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('manualExpenses');

  @override
  Stream<List<ManualExpense>> watchExpenses(String userId) {
    return _collection
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map(ManualExpense.fromDoc).toList());
  }

  @override
  Future<String> addExpense(ManualExpense expense) async {
    final doc = await _collection.add(expense.toMap());
    return doc.id;
  }

  @override
  Future<void> deleteExpense(String id) async {
    await _collection.doc(id).delete();
  }
}
