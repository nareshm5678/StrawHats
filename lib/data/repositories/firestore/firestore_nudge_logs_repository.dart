import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/nudge_log.dart';
import '../nudge_logs_repository.dart';

class FirestoreNudgeLogsRepository implements NudgeLogsRepository {
  FirestoreNudgeLogsRepository(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('nudges');

  @override
  Stream<List<NudgeLog>> watchLogs(String userId) {
    return _collection
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map(NudgeLog.fromDoc).toList());
  }

  @override
  Future<String> addLog(NudgeLog log) async {
    final doc = await _collection.add(log.toMap());
    return doc.id;
  }
}
