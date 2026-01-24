import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/spending_challenge.dart';
import '../spending_challenges_repository.dart';

class FirestoreSpendingChallengesRepository
    implements SpendingChallengesRepository {
  FirestoreSpendingChallengesRepository(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('challenges');

  @override
  Stream<List<SpendingChallenge>> watchChallenges(String userId) {
    return _collection
        .where('userId', isEqualTo: userId)
        .orderBy('startDate', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map(SpendingChallenge.fromDoc).toList());
  }

  @override
  Future<String> addChallenge(SpendingChallenge challenge) async {
    final doc = await _collection.add(challenge.toMap());
    return doc.id;
  }

  @override
  Future<void> updateChallenge(SpendingChallenge challenge) async {
    await _collection
        .doc(challenge.id)
        .set(challenge.toMap(), SetOptions(merge: true));
  }

  @override
  Future<void> deleteChallenge(String id) async {
    await _collection.doc(id).delete();
  }
}
