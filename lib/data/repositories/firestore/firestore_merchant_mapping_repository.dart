import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/merchant_mapping.dart';
import '../merchant_mapping_repository.dart';

class FirestoreMerchantMappingRepository implements MerchantMappingRepository {
  FirestoreMerchantMappingRepository(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('merchantMappings');

  @override
  Future<MerchantMapping?> fetchMapping({
    required String userId,
    required String merchantKey,
  }) async {
    final snapshot = await _collection
        .where('userId', isEqualTo: userId)
        .where('merchantKey', isEqualTo: merchantKey)
        .limit(1)
        .get();
    if (snapshot.docs.isEmpty) {
      return null;
    }
    return MerchantMapping.fromDoc(snapshot.docs.first);
  }

  @override
  Stream<List<MerchantMapping>> watchMappings(String userId) {
    return _collection
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map(MerchantMapping.fromDoc).toList());
  }

  @override
  Future<String> upsertMapping(MerchantMapping mapping) async {
    if (mapping.id.isEmpty) {
      final doc = await _collection.add(mapping.toMap());
      return doc.id;
    }
    await _collection
        .doc(mapping.id)
        .set(mapping.toMap(), SetOptions(merge: true));
    return mapping.id;
  }
}
