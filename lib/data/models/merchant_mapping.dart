import 'package:cloud_firestore/cloud_firestore.dart';

class MerchantMapping {
  const MerchantMapping({
    required this.id,
    required this.userId,
    required this.merchantKey,
    required this.displayName,
    required this.categoryId,
    required this.updatedAt,
  });

  final String id;
  final String userId;
  final String merchantKey;
  final String displayName;
  final String categoryId;
  final DateTime updatedAt;

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'merchantKey': merchantKey,
      'displayName': displayName,
      'categoryId': categoryId,
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  factory MerchantMapping.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return MerchantMapping(
      id: doc.id,
      userId: data['userId'] as String? ?? '',
      merchantKey: data['merchantKey'] as String? ?? '',
      displayName: data['displayName'] as String? ?? '',
      categoryId: data['categoryId'] as String? ?? 'other',
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  MerchantMapping copyWith({
    String? id,
    String? userId,
    String? merchantKey,
    String? displayName,
    String? categoryId,
    DateTime? updatedAt,
  }) {
    return MerchantMapping(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      merchantKey: merchantKey ?? this.merchantKey,
      displayName: displayName ?? this.displayName,
      categoryId: categoryId ?? this.categoryId,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
