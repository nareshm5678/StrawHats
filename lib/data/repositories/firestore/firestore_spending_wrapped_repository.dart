import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/spending_wrapped.dart';
import '../spending_wrapped_repository.dart';

class FirestoreSpendingWrappedRepository implements SpendingWrappedRepository {
  FirestoreSpendingWrappedRepository(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('wrapped_summary');

  @override
  Stream<List<SpendingWrapped>> watchWrapped(String userId) {
    return _collection
        .where('userId', isEqualTo: userId)
        .orderBy('year', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map(SpendingWrapped.fromDoc).toList());
  }

  @override
  Future<void> saveWrapped(SpendingWrapped wrapped) async {
    if (wrapped.id.isEmpty) {
      await _collection.add(wrapped.toMap());
      return;
    }
    await _collection
        .doc(wrapped.id)
        .set(wrapped.toMap(), SetOptions(merge: true));
  }
}
