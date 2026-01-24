import 'package:cloud_firestore/cloud_firestore.dart';

class ManualExpense {
  const ManualExpense({
    required this.id,
    required this.userId,
    required this.title,
    required this.categoryId,
    required this.amount,
    required this.currency,
    required this.createdAt,
    this.note,
  });

  final String id;
  final String userId;
  final String title;
  final String categoryId;
  final double amount;
  final String currency;
  final DateTime createdAt;
  final String? note;

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'title': title,
      'categoryId': categoryId,
      'amount': amount,
      'currency': currency,
      'createdAt': Timestamp.fromDate(createdAt),
      'note': note,
    };
  }

  factory ManualExpense.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return ManualExpense(
      id: doc.id,
      userId: data['userId'] as String? ?? '',
      title: data['title'] as String? ?? '',
      categoryId: data['categoryId'] as String? ?? 'other',
      amount: (data['amount'] as num?)?.toDouble() ?? 0,
      currency: data['currency'] as String? ?? 'INR',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      note: data['note'] as String?,
    );
  }

  ManualExpense copyWith({
    String? id,
    String? userId,
    String? title,
    String? categoryId,
    double? amount,
    String? currency,
    DateTime? createdAt,
    String? note,
  }) {
    return ManualExpense(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      categoryId: categoryId ?? this.categoryId,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      createdAt: createdAt ?? this.createdAt,
      note: note ?? this.note,
    );
  }
}
