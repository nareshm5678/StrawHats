import 'package:cloud_firestore/cloud_firestore.dart';

class SpendingReport {
  const SpendingReport({
    required this.id,
    required this.userId,
    required this.periodStart,
    required this.periodEnd,
    required this.totalSpend,
    required this.topCategoryId,
    required this.topCategorySpend,
    required this.microSpendCount,
    required this.microSpendTotal,
    required this.repeatMerchant,
    required this.repeatMerchantCount,
    required this.updatedAt,
    this.highlights = const [],
  });

  final String id;
  final String userId;
  final DateTime periodStart;
  final DateTime periodEnd;
  final double totalSpend;
  final String topCategoryId;
  final double topCategorySpend;
  final int microSpendCount;
  final double microSpendTotal;
  final String repeatMerchant;
  final int repeatMerchantCount;
  final List<String> highlights;
  final DateTime updatedAt;

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'periodStart': Timestamp.fromDate(periodStart),
      'periodEnd': Timestamp.fromDate(periodEnd),
      'totalSpend': totalSpend,
      'topCategoryId': topCategoryId,
      'topCategorySpend': topCategorySpend,
      'microSpendCount': microSpendCount,
      'microSpendTotal': microSpendTotal,
      'repeatMerchant': repeatMerchant,
      'repeatMerchantCount': repeatMerchantCount,
      'highlights': highlights,
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  factory SpendingReport.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return SpendingReport(
      id: doc.id,
      userId: data['userId'] as String? ?? '',
      periodStart:
          (data['periodStart'] as Timestamp?)?.toDate() ?? DateTime.now(),
      periodEnd:
          (data['periodEnd'] as Timestamp?)?.toDate() ?? DateTime.now(),
      totalSpend: (data['totalSpend'] as num?)?.toDouble() ?? 0,
      topCategoryId: data['topCategoryId'] as String? ?? 'other',
      topCategorySpend: (data['topCategorySpend'] as num?)?.toDouble() ?? 0,
      microSpendCount: (data['microSpendCount'] as num?)?.toInt() ?? 0,
      microSpendTotal: (data['microSpendTotal'] as num?)?.toDouble() ?? 0,
      repeatMerchant: data['repeatMerchant'] as String? ?? '',
      repeatMerchantCount:
          (data['repeatMerchantCount'] as num?)?.toInt() ?? 0,
      highlights: _stringList(data['highlights']),
      updatedAt:
          (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  SpendingReport copyWith({
    String? id,
    String? userId,
    DateTime? periodStart,
    DateTime? periodEnd,
    double? totalSpend,
    String? topCategoryId,
    double? topCategorySpend,
    int? microSpendCount,
    double? microSpendTotal,
    String? repeatMerchant,
    int? repeatMerchantCount,
    List<String>? highlights,
    DateTime? updatedAt,
  }) {
    return SpendingReport(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      periodStart: periodStart ?? this.periodStart,
      periodEnd: periodEnd ?? this.periodEnd,
      totalSpend: totalSpend ?? this.totalSpend,
      topCategoryId: topCategoryId ?? this.topCategoryId,
      topCategorySpend: topCategorySpend ?? this.topCategorySpend,
      microSpendCount: microSpendCount ?? this.microSpendCount,
      microSpendTotal: microSpendTotal ?? this.microSpendTotal,
      repeatMerchant: repeatMerchant ?? this.repeatMerchant,
      repeatMerchantCount: repeatMerchantCount ?? this.repeatMerchantCount,
      highlights: highlights ?? this.highlights,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static List<String> _stringList(Object? value) {
    if (value is Iterable) {
      return value.whereType<String>().toList();
    }
    return [];
  }
}
