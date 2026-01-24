import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/spending_report.dart';
import '../spending_reports_repository.dart';

class FirestoreSpendingReportsRepository implements SpendingReportsRepository {
  FirestoreSpendingReportsRepository(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('reports');

  @override
  Stream<List<SpendingReport>> watchReports(String userId) {
    return _collection
        .where('userId', isEqualTo: userId)
        .orderBy('periodStart', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map(SpendingReport.fromDoc).toList());
  }

  @override
  Future<void> saveReport(SpendingReport report) async {
    if (report.id.isEmpty) {
      await _collection.add(report.toMap());
      return;
    }
    await _collection.doc(report.id).set(report.toMap(), SetOptions(merge: true));
  }
}
