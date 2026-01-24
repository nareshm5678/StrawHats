import 'package:cloud_firestore/cloud_firestore.dart';

enum NudgeType {
  budgetWarning,
  microSpend,
  duplicate,
  bigPayment,
  ghostMoney,
  spendingWrapped,
  manualCheckIn,
  generic,
}

class NudgeLog {
  const NudgeLog({
    required this.id,
    required this.userId,
    required this.type,
    required this.title,
    required this.message,
    required this.createdAt,
    this.categoryId,
    this.merchantName,
    this.amount,
  });

  final String id;
  final String userId;
  final NudgeType type;
  final String title;
  final String message;
  final String? categoryId;
  final String? merchantName;
  final double? amount;
  final DateTime createdAt;

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'type': type.name,
      'title': title,
      'message': message,
      'categoryId': categoryId,
      'merchantName': merchantName,
      'amount': amount,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory NudgeLog.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return NudgeLog(
      id: doc.id,
      userId: data['userId'] as String? ?? '',
      type: _typeFromValue(data['type'] as String?),
      title: data['title'] as String? ?? '',
      message: data['message'] as String? ?? '',
      categoryId: data['categoryId'] as String?,
      merchantName: data['merchantName'] as String?,
      amount: (data['amount'] as num?)?.toDouble(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  NudgeLog copyWith({
    String? id,
    String? userId,
    NudgeType? type,
    String? title,
    String? message,
    String? categoryId,
    String? merchantName,
    double? amount,
    DateTime? createdAt,
  }) {
    return NudgeLog(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      type: type ?? this.type,
      title: title ?? this.title,
      message: message ?? this.message,
      categoryId: categoryId ?? this.categoryId,
      merchantName: merchantName ?? this.merchantName,
      amount: amount ?? this.amount,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  static NudgeType _typeFromValue(String? value) {
    return NudgeType.values.firstWhere(
      (type) => type.name == value,
      orElse: () => NudgeType.generic,
    );
  }
}
