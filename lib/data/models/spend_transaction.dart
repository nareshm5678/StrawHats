import 'package:cloud_firestore/cloud_firestore.dart';

enum TransactionStatus { success, pending, failed, saved }

class SpendTransaction {
  const SpendTransaction({
    required this.id,
    required this.userId,
    required this.merchantName,
    required this.merchantKey,
    required this.categoryId,
    required this.amount,
    required this.currency,
    required this.status,
    required this.createdAt,
    this.note,
    this.warning,
  });

  final String id;
  final String userId;
  final String merchantName;
  final String merchantKey;
  final String categoryId;
  final double amount;
  final String currency;
  final TransactionStatus status;
  final DateTime createdAt;
  final String? note;
  final String? warning;

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'merchantName': merchantName,
      'merchantKey': merchantKey,
      'categoryId': categoryId,
      'amount': amount,
      'currency': currency,
      'status': status.name,
      'createdAt': Timestamp.fromDate(createdAt),
      'note': note,
      'warning': warning,
    };
  }

  factory SpendTransaction.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return SpendTransaction(
      id: doc.id,
      userId: data['userId'] as String? ?? '',
      merchantName: data['merchantName'] as String? ?? '',
      merchantKey: data['merchantKey'] as String? ?? '',
      categoryId: data['categoryId'] as String? ?? 'other',
      amount: (data['amount'] as num?)?.toDouble() ?? 0,
      currency: data['currency'] as String? ?? 'INR',
      status: _statusFromValue(data['status'] as String?),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      note: data['note'] as String?,
      warning: data['warning'] as String?,
    );
  }

  SpendTransaction copyWith({
    String? id,
    String? userId,
    String? merchantName,
    String? merchantKey,
    String? categoryId,
    double? amount,
    String? currency,
    TransactionStatus? status,
    DateTime? createdAt,
    String? note,
    String? warning,
  }) {
    return SpendTransaction(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      merchantName: merchantName ?? this.merchantName,
      merchantKey: merchantKey ?? this.merchantKey,
      categoryId: categoryId ?? this.categoryId,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      note: note ?? this.note,
      warning: warning ?? this.warning,
    );
  }

  static TransactionStatus _statusFromValue(String? value) {
    return TransactionStatus.values.firstWhere(
      (status) => status.name == value,
      orElse: () => TransactionStatus.pending,
    );
  }
}
