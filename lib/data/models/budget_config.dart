import 'package:cloud_firestore/cloud_firestore.dart';

class MicroCategoryRule {
  const MicroCategoryRule({
    required this.id,
    required this.minAmount,
    required this.maxAmount,
    required this.rangeLabel,
    required this.frequencyThreshold,
    required this.timeWindow,
    required this.enabled,
  });

  final String id;
  final double minAmount;
  final double maxAmount;
  final String rangeLabel;
  final int frequencyThreshold;
  final String timeWindow;
  final bool enabled;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'minAmount': minAmount,
      'maxAmount': maxAmount,
      'range': rangeLabel,
      'frequencyThreshold': frequencyThreshold,
      'timeWindow': timeWindow,
      'enabled': enabled,
    };
  }

  factory MicroCategoryRule.fromMap(Map<String, dynamic> map) {
    return MicroCategoryRule(
      id: map['id'] as String? ?? '',
      minAmount: (map['minAmount'] as num?)?.toDouble() ?? 0,
      maxAmount: (map['maxAmount'] as num?)?.toDouble() ?? 0,
      rangeLabel: map['range'] as String? ?? '',
      frequencyThreshold: (map['frequencyThreshold'] as num?)?.toInt() ?? 0,
      timeWindow: map['timeWindow'] as String? ?? 'day',
      enabled: map['enabled'] as bool? ?? true,
    );
  }

  MicroCategoryRule copyWith({
    String? id,
    double? minAmount,
    double? maxAmount,
    String? rangeLabel,
    int? frequencyThreshold,
    String? timeWindow,
    bool? enabled,
  }) {
    return MicroCategoryRule(
      id: id ?? this.id,
      minAmount: minAmount ?? this.minAmount,
      maxAmount: maxAmount ?? this.maxAmount,
      rangeLabel: rangeLabel ?? this.rangeLabel,
      frequencyThreshold: frequencyThreshold ?? this.frequencyThreshold,
      timeWindow: timeWindow ?? this.timeWindow,
      enabled: enabled ?? this.enabled,
    );
  }
}

class BudgetConfig {
  const BudgetConfig({
    required this.userId,
    required this.monthlyBudget,
    required this.weeklyFoodLimit,
    required this.shoppingMonthlyLimit,
    required this.bigPaymentThreshold,
    required this.duplicateWindowMinutes,
    required this.coolingTimerSeconds,
    required this.enableBudgetWarning,
    required this.enableFoodRepeatWarning,
    required this.enableMicroSpendReminders,
    required this.enableDuplicateShield,
    required this.enableGhostMoney,
    required this.enableSpendingWrapped,
    required this.microCategories,
    required this.updatedAt,
  });

  final String userId;
  final double monthlyBudget;
  final double weeklyFoodLimit;
  final double shoppingMonthlyLimit;
  final double bigPaymentThreshold;
  final int duplicateWindowMinutes;
  final int coolingTimerSeconds;
  final bool enableBudgetWarning;
  final bool enableFoodRepeatWarning;
  final bool enableMicroSpendReminders;
  final bool enableDuplicateShield;
  final bool enableGhostMoney;
  final bool enableSpendingWrapped;
  final List<MicroCategoryRule> microCategories;
  final DateTime updatedAt;

  static BudgetConfig defaults(String userId) {
    return BudgetConfig(
      userId: userId,
      monthlyBudget: 70000,
      weeklyFoodLimit: 5000,
      shoppingMonthlyLimit: 15000,
      bigPaymentThreshold: 15000,
      duplicateWindowMinutes: 60,
      coolingTimerSeconds: 6,
      enableBudgetWarning: true,
      enableFoodRepeatWarning: true,
      enableMicroSpendReminders: true,
      enableDuplicateShield: true,
      enableGhostMoney: false,
      enableSpendingWrapped: true,
      microCategories: const [
        MicroCategoryRule(
          id: '1',
          minAmount: 10,
          maxAmount: 20,
          rangeLabel: '₹10-20',
          frequencyThreshold: 5,
          timeWindow: 'day',
          enabled: true,
        ),
        MicroCategoryRule(
          id: '2',
          minAmount: 21,
          maxAmount: 30,
          rangeLabel: '₹21-30',
          frequencyThreshold: 4,
          timeWindow: 'day',
          enabled: true,
        ),
        MicroCategoryRule(
          id: '3',
          minAmount: 31,
          maxAmount: 40,
          rangeLabel: '₹31-40',
          frequencyThreshold: 4,
          timeWindow: 'day',
          enabled: true,
        ),
        MicroCategoryRule(
          id: '4',
          minAmount: 41,
          maxAmount: 50,
          rangeLabel: '₹41-50',
          frequencyThreshold: 3,
          timeWindow: 'day',
          enabled: false,
        ),
        MicroCategoryRule(
          id: '5',
          minAmount: 51,
          maxAmount: 70,
          rangeLabel: '₹51-70',
          frequencyThreshold: 3,
          timeWindow: 'day',
          enabled: false,
        ),
        MicroCategoryRule(
          id: '6',
          minAmount: 71,
          maxAmount: 99,
          rangeLabel: '₹71-99',
          frequencyThreshold: 2,
          timeWindow: 'day',
          enabled: false,
        ),
      ],
      updatedAt: DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'monthlyBudget': monthlyBudget,
      'weeklyFoodLimit': weeklyFoodLimit,
      'shoppingMonthlyLimit': shoppingMonthlyLimit,
      'bigPaymentThreshold': bigPaymentThreshold,
      'duplicateWindowMinutes': duplicateWindowMinutes,
      'coolingTimerSeconds': coolingTimerSeconds,
      'enableBudgetWarning': enableBudgetWarning,
      'enableFoodRepeatWarning': enableFoodRepeatWarning,
      'enableMicroSpendReminders': enableMicroSpendReminders,
      'enableDuplicateShield': enableDuplicateShield,
      'enableGhostMoney': enableGhostMoney,
      'enableSpendingWrapped': enableSpendingWrapped,
      'microCategories': microCategories.map((rule) => rule.toMap()).toList(),
      'createdAt': Timestamp.fromDate(updatedAt),
    };
  }

  factory BudgetConfig.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final microData = (data['microCategories'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(MicroCategoryRule.fromMap)
        .toList();
    final createdOrUpdated =
        (data['createdAt'] as Timestamp?) ?? (data['updatedAt'] as Timestamp?);
    return BudgetConfig(
      userId: data['userId'] as String? ?? doc.id,
      monthlyBudget: (data['monthlyBudget'] as num?)?.toDouble() ?? 0,
      weeklyFoodLimit: (data['weeklyFoodLimit'] as num?)?.toDouble() ?? 0,
      shoppingMonthlyLimit:
          (data['shoppingMonthlyLimit'] as num?)?.toDouble() ?? 0,
      bigPaymentThreshold:
          (data['bigPaymentThreshold'] as num?)?.toDouble() ?? 0,
      duplicateWindowMinutes:
          (data['duplicateWindowMinutes'] as num?)?.toInt() ?? 0,
      coolingTimerSeconds:
          (data['coolingTimerSeconds'] as num?)?.toInt() ?? 6,
      enableBudgetWarning: data['enableBudgetWarning'] as bool? ?? true,
      enableFoodRepeatWarning: data['enableFoodRepeatWarning'] as bool? ?? true,
      enableMicroSpendReminders:
          data['enableMicroSpendReminders'] as bool? ?? true,
      enableDuplicateShield: data['enableDuplicateShield'] as bool? ?? true,
      enableGhostMoney: data['enableGhostMoney'] as bool? ?? false,
      enableSpendingWrapped: data['enableSpendingWrapped'] as bool? ?? true,
      microCategories: microData,
      updatedAt: createdOrUpdated?.toDate() ?? DateTime.now(),
    );
  }

  BudgetConfig copyWith({
    String? userId,
    double? monthlyBudget,
    double? weeklyFoodLimit,
    double? shoppingMonthlyLimit,
    double? bigPaymentThreshold,
    int? duplicateWindowMinutes,
    int? coolingTimerSeconds,
    bool? enableBudgetWarning,
    bool? enableFoodRepeatWarning,
    bool? enableMicroSpendReminders,
    bool? enableDuplicateShield,
    bool? enableGhostMoney,
    bool? enableSpendingWrapped,
    List<MicroCategoryRule>? microCategories,
    DateTime? updatedAt,
  }) {
    return BudgetConfig(
      userId: userId ?? this.userId,
      monthlyBudget: monthlyBudget ?? this.monthlyBudget,
      weeklyFoodLimit: weeklyFoodLimit ?? this.weeklyFoodLimit,
      shoppingMonthlyLimit: shoppingMonthlyLimit ?? this.shoppingMonthlyLimit,
      bigPaymentThreshold: bigPaymentThreshold ?? this.bigPaymentThreshold,
      duplicateWindowMinutes:
          duplicateWindowMinutes ?? this.duplicateWindowMinutes,
      coolingTimerSeconds: coolingTimerSeconds ?? this.coolingTimerSeconds,
      enableBudgetWarning: enableBudgetWarning ?? this.enableBudgetWarning,
      enableFoodRepeatWarning:
          enableFoodRepeatWarning ?? this.enableFoodRepeatWarning,
      enableMicroSpendReminders:
          enableMicroSpendReminders ?? this.enableMicroSpendReminders,
      enableDuplicateShield: enableDuplicateShield ?? this.enableDuplicateShield,
      enableGhostMoney: enableGhostMoney ?? this.enableGhostMoney,
      enableSpendingWrapped: enableSpendingWrapped ?? this.enableSpendingWrapped,
      microCategories: microCategories ?? this.microCategories,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
