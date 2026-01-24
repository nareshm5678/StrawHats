import 'package:cloud_firestore/cloud_firestore.dart';

class SpendingWrapped {
  const SpendingWrapped({
    required this.id,
    required this.userId,
    required this.year,
    required this.totalSpend,
    required this.topCategoryId,
    required this.topCategorySpend,
    required this.mostFrequentMerchant,
    required this.mostFrequentMerchantCount,
    required this.microSpendCount,
    required this.microSpendTotal,
    required this.splurgeCount,
    required this.splurgeTotal,
    required this.updatedAt,
    this.highlights = const [],
    this.rituals = const [],
  });

  final String id;
  final String userId;
  final int year;
  final double totalSpend;
  final String topCategoryId;
  final double topCategorySpend;
  final String mostFrequentMerchant;
  final int mostFrequentMerchantCount;
  final int microSpendCount;
  final double microSpendTotal;
  final int splurgeCount;
  final double splurgeTotal;
  final List<String> highlights;
  final List<String> rituals;
  final DateTime updatedAt;

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'year': year,
      'totalSpend': totalSpend,
      'topCategoryId': topCategoryId,
      'topCategorySpend': topCategorySpend,
      'mostFrequentMerchant': mostFrequentMerchant,
      'mostFrequentMerchantCount': mostFrequentMerchantCount,
      'microSpendCount': microSpendCount,
      'microSpendTotal': microSpendTotal,
      'splurgeCount': splurgeCount,
      'splurgeTotal': splurgeTotal,
      'highlights': highlights,
      'rituals': rituals,
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  factory SpendingWrapped.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return SpendingWrapped(
      id: doc.id,
      userId: data['userId'] as String? ?? '',
      year: (data['year'] as num?)?.toInt() ?? DateTime.now().year,
      totalSpend: (data['totalSpend'] as num?)?.toDouble() ?? 0,
      topCategoryId: data['topCategoryId'] as String? ?? 'other',
      topCategorySpend: (data['topCategorySpend'] as num?)?.toDouble() ?? 0,
      mostFrequentMerchant: data['mostFrequentMerchant'] as String? ?? '',
      mostFrequentMerchantCount:
          (data['mostFrequentMerchantCount'] as num?)?.toInt() ?? 0,
      microSpendCount: (data['microSpendCount'] as num?)?.toInt() ?? 0,
      microSpendTotal: (data['microSpendTotal'] as num?)?.toDouble() ?? 0,
      splurgeCount: (data['splurgeCount'] as num?)?.toInt() ?? 0,
      splurgeTotal: (data['splurgeTotal'] as num?)?.toDouble() ?? 0,
      highlights: _stringList(data['highlights']),
      rituals: _stringList(data['rituals']),
      updatedAt:
          (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  SpendingWrapped copyWith({
    String? id,
    String? userId,
    int? year,
    double? totalSpend,
    String? topCategoryId,
    double? topCategorySpend,
    String? mostFrequentMerchant,
    int? mostFrequentMerchantCount,
    int? microSpendCount,
    double? microSpendTotal,
    int? splurgeCount,
    double? splurgeTotal,
    List<String>? highlights,
    List<String>? rituals,
    DateTime? updatedAt,
  }) {
    return SpendingWrapped(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      year: year ?? this.year,
      totalSpend: totalSpend ?? this.totalSpend,
      topCategoryId: topCategoryId ?? this.topCategoryId,
      topCategorySpend: topCategorySpend ?? this.topCategorySpend,
      mostFrequentMerchant: mostFrequentMerchant ?? this.mostFrequentMerchant,
      mostFrequentMerchantCount:
          mostFrequentMerchantCount ?? this.mostFrequentMerchantCount,
      microSpendCount: microSpendCount ?? this.microSpendCount,
      microSpendTotal: microSpendTotal ?? this.microSpendTotal,
      splurgeCount: splurgeCount ?? this.splurgeCount,
      splurgeTotal: splurgeTotal ?? this.splurgeTotal,
      highlights: highlights ?? this.highlights,
      rituals: rituals ?? this.rituals,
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
