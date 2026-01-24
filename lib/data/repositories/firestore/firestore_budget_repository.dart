import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/budget_config.dart';
import '../budget_repository.dart';

class FirestoreBudgetRepository implements BudgetRepository {
  FirestoreBudgetRepository(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('budgets');

  @override
  Stream<BudgetConfig> watchBudget(String userId) {
    return _collection.doc(userId).snapshots().map((doc) {
      if (!doc.exists) {
        return BudgetConfig.defaults(userId);
      }
      return BudgetConfig.fromDoc(doc);
    });
  }

  @override
  Future<void> saveBudget(BudgetConfig config) async {
    await _collection
        .doc(config.userId)
        .set(config.toMap(), SetOptions(merge: true));
  }
}
