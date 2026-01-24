import 'package:cloud_firestore/cloud_firestore.dart';

enum ChallengeStatus { active, completed, archived }

enum ChallengeType { noSpendDays, categoryCap, weeklyLimit, mindfulPause }

class SpendingChallenge {
  const SpendingChallenge({
    required this.id,
    required this.userId,
    required this.title,
    required this.description,
    required this.type,
    required this.status,
    required this.targetValue,
    required this.progressValue,
    required this.startDate,
    required this.endDate,
    required this.createdAt,
    this.categoryId,
  });

  final String id;
  final String userId;
  final String title;
  final String description;
  final ChallengeType type;
  final ChallengeStatus status;
  final double targetValue;
  final double progressValue;
  final DateTime startDate;
  final DateTime endDate;
  final DateTime createdAt;
  final String? categoryId;

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'title': title,
      'description': description,
      'type': type.name,
      'status': status.name,
      'targetValue': targetValue,
      'progressValue': progressValue,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'createdAt': Timestamp.fromDate(createdAt),
      'categoryId': categoryId,
    };
  }

  factory SpendingChallenge.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};
    return SpendingChallenge(
      id: doc.id,
      userId: data['userId'] as String? ?? '',
      title: data['title'] as String? ?? '',
      description: data['description'] as String? ?? '',
      type: _typeFromValue(data['type'] as String?),
      status: _statusFromValue(data['status'] as String?),
      targetValue: (data['targetValue'] as num?)?.toDouble() ?? 0,
      progressValue: (data['progressValue'] as num?)?.toDouble() ?? 0,
      startDate: (data['startDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      endDate: (data['endDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      categoryId: data['categoryId'] as String?,
    );
  }

  SpendingChallenge copyWith({
    String? id,
    String? userId,
    String? title,
    String? description,
    ChallengeType? type,
    ChallengeStatus? status,
    double? targetValue,
    double? progressValue,
    DateTime? startDate,
    DateTime? endDate,
    DateTime? createdAt,
    String? categoryId,
  }) {
    return SpendingChallenge(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      description: description ?? this.description,
      type: type ?? this.type,
      status: status ?? this.status,
      targetValue: targetValue ?? this.targetValue,
      progressValue: progressValue ?? this.progressValue,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      createdAt: createdAt ?? this.createdAt,
      categoryId: categoryId ?? this.categoryId,
    );
  }

  static ChallengeType _typeFromValue(String? value) {
    return ChallengeType.values.firstWhere(
      (type) => type.name == value,
      orElse: () => ChallengeType.mindfulPause,
    );
  }

  static ChallengeStatus _statusFromValue(String? value) {
    return ChallengeStatus.values.firstWhere(
      (status) => status.name == value,
      orElse: () => ChallengeStatus.active,
    );
  }
}
