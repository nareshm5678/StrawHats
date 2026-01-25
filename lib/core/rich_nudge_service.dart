import 'dart:math';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:vibration/vibration.dart';

import '../data/models/budget_config.dart';
import '../data/models/spend_transaction.dart';

class RichNudgeService {
  static final _rand = Random();

  static Future<void> vibrateNudge() async {
    if ((await Vibration.hasVibrator()) ?? false) {
      Vibration.vibrate(pattern: [0, 100, 50, 100]);
    }
  }

  static Map<String, String> bigPaymentMsg(double amt, double limit) {
    final messages = [
      {
        'title': 'Large payment alert! 💰',
        'message':
            'You\'re about to pay ₹${amt.toStringAsFixed(0)}, which exceeds your limit of ₹${limit.toStringAsFixed(0)}. This is ${((amt / limit - 1) * 100).toStringAsFixed(0)}% over your usual spending.',
      },
      {
        'title': 'Whoa, big spender! 🎯',
        'message':
            'Paying ₹${amt.toStringAsFixed(0)} is quite a lot! Your comfort limit is ₹${limit.toStringAsFixed(0)}. Want to proceed anyway?',
      },
      {
        'title': 'Double-check time 🤔',
        'message':
            'This ₹${amt.toStringAsFixed(0)} payment is unusually high for you (limit: ₹${limit.toStringAsFixed(0)}). Make sure everything looks right!',
      },
    ];
    return messages[_rand.nextInt(messages.length)];
  }

  static Map<String, String> monthlyBudgetAlreadyExceededMsg(
      double budget, double spent, double amount) {
    final overBy = (spent - budget).clamp(0, double.infinity);
    final newTotal = spent + amount;
    final messages = [
      {
        'title': 'Already over budget ⚠️',
        'message':
            'You are already ₹${overBy.toStringAsFixed(0)} over your ₹${budget.toStringAsFixed(0)} monthly budget. This ₹${amount.toStringAsFixed(0)} payment will take you to ₹${newTotal.toStringAsFixed(0)}.',
      },
      {
        'title': 'Budget exceeded 🚨',
        'message':
            'Your spending is already past ₹${budget.toStringAsFixed(0)}. Adding ₹${amount.toStringAsFixed(0)} increases the overage to ₹${(newTotal - budget).toStringAsFixed(0)}.',
      },
      {
        'title': 'Pause & reflect 🧾',
        'message':
            'You’ve crossed your monthly limit. This payment will deepen the overspend to ₹${(newTotal - budget).toStringAsFixed(0)}. Proceed anyway?',
      },
    ];
    return messages[_rand.nextInt(messages.length)];
  }

  static Map<String, String> monthlyBudgetMsg(
      double budget, double spent, double amount) {
    final newTotal = spent + amount;
    final percentOver = ((newTotal / budget - 1) * 100).toStringAsFixed(0);

    final messages = [
      {
        'title': 'Budget alert! 📊',
        'message':
            'You\'ve already spent ₹${spent.toStringAsFixed(0)} this month. Adding ₹${amount.toStringAsFixed(0)} will take you to ₹${newTotal.toStringAsFixed(0)} — that\'s $percentOver% over your ₹${budget.toStringAsFixed(0)} budget!',
      },
      {
        'title': 'Monthly limit reached! 🚨',
        'message':
            'Your month-to-date spending is ₹${spent.toStringAsFixed(0)}. This payment puts you ₹${(newTotal - budget).toStringAsFixed(0)} over your ₹${budget.toStringAsFixed(0)} budget.',
      },
      {
        'title': 'Slow down there! 🛑',
        'message':
            'You\'ve used ${((spent / budget) * 100).toStringAsFixed(0)}% of your monthly budget. This ₹${amount.toStringAsFixed(0)} payment will push you over the edge.',
      },
    ];
    return messages[_rand.nextInt(messages.length)];
  }

  static Map<String, String> duplicateMsg(String receiver, double amount) {
    final messages = [
      {
        'title': 'Déjà vu? 🔄',
        'message':
            'You recently paid ₹${amount.toStringAsFixed(0)} to $receiver. This looks like it might be a duplicate payment.',
      },
      {
        'title': 'Already paid? 🤷',
        'message':
            'Hold on! You sent the same amount (₹${amount.toStringAsFixed(0)}) to $receiver very recently. Double payment by mistake?',
      },
      {
        'title': 'Possible duplicate 👀',
        'message':
            'Our records show you already paid $receiver ₹${amount.toStringAsFixed(0)} recently. Want to proceed anyway?',
      },
    ];
    return messages[_rand.nextInt(messages.length)];
  }

  static Map<String, String> microSpendMsg(int count, String range, double amount) {
    final messages = [
      {
        'title': 'Small spends add up! 💸',
        'message':
            'This is your ${_ordinal(count + 1)} payment of ₹${amount.toStringAsFixed(0)} in the $range range. You\'ve made $count similar payments recently.',
      },
      {
        'title': 'Frequent small payment 📱',
        'message':
            'You\'ve already made $count payments in the $range category. Adding another ₹${amount.toStringAsFixed(0)}?',
      },
      {
        'title': 'Pattern detected 📈',
        'message':
            'That\'s ${count + 1} payments around ₹${amount.toStringAsFixed(0)} recently. These small amounts can really add up!',
      },
    ];
    return messages[_rand.nextInt(messages.length)];
  }

  static String _ordinal(int number) {
    if (number >= 11 && number <= 13) return '${number}th';
    switch (number % 10) {
      case 1:
        return '${number}st';
      case 2:
        return '${number}nd';
      case 3:
        return '${number}rd';
      default:
        return '${number}th';
    }
  }

  static Future<void> saveNudge({
    required String uid,
    required String type,
    required double amount,
    required String message,
    required String action,
  }) async {
    await FirebaseFirestore.instance.collection('nudges').add({
      'type': type,
      'userId': uid,
      'amount': amount,
      'message': message,
      'action': action,
      'createdAt': Timestamp.now(),
    });
  }

  static Future<bool> isDuplicatePayment({
    required String merchantKey,
    required double amount,
    required String userId,
    int? duplicateWindowMinutesOverride,
  }) async {
    final int duplicateWindowMinutes = duplicateWindowMinutesOverride ?? 5;
    final DateTime timeAgo =
        DateTime.now().subtract(Duration(minutes: duplicateWindowMinutes));

    final snapshot = await FirebaseFirestore.instance
        .collection('transactions')
        .where('userId', isEqualTo: userId)
        .where('merchantKey', isEqualTo: merchantKey)
        .orderBy('createdAt', descending: true)
        .limit(20)
        .get();

    for (var doc in snapshot.docs) {
      final timestamp = (doc['createdAt'] as Timestamp).toDate();

      final prevAmount = (doc['amount'] as num).toDouble();

      if (timestamp.isAfter(timeAgo) && (prevAmount - amount).abs() <= 1) {
        return true;
      }
    }

    return false;
  }

  static Future<int> countMicroSpends({
    required String userId,
    required double minAmount,
    required double maxAmount,
    required String timeWindow,
  }) async {
    final txnSnap = await FirebaseFirestore.instance
        .collection('transactions')
        .where('userId', isEqualTo: userId)
        .where('amount', isGreaterThanOrEqualTo: minAmount)
        .where('amount', isLessThanOrEqualTo: maxAmount)
        .get();

    int count = 0;
    final now = DateTime.now();

    for (var d in txnSnap.docs) {
      final ts = d['createdAt'] as Timestamp;
      final dt = ts.toDate();

      bool inWindow = false;
      if (timeWindow == 'day') {
        inWindow =
            dt.year == now.year && dt.month == now.month && dt.day == now.day;
      } else if (timeWindow == 'week') {
        final weekStart = now.subtract(Duration(days: now.weekday - 1));
        final weekEnd = weekStart.add(const Duration(days: 6));
        inWindow = dt.isAfter(weekStart) && dt.isBefore(weekEnd);
      } else if (timeWindow == 'month') {
        inWindow = dt.year == now.year && dt.month == now.month;
      }

      if (inWindow) count++;
    }

    return count;
  }

  static Future<bool> showNudgeSheet(
    BuildContext context, {
    required Map<String, String> content,
    required Color iconColor,
    required IconData icon,
  }) async {
    await vibrateNudge();

    final res = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _AnimatedNudgeSheet(
        title: content['title']!,
        message: content['message']!,
        iconColor: iconColor,
        icon: icon,
      ),
    );

    return res ?? false;
  }

  static Future<NudgeCheckResult> checkAndShowNudges({
    required BuildContext context,
    required double amount,
    required String receiver,
    required String userId,
    BudgetConfig? budgetConfig,
    List<SpendTransaction>? recentTransactions,
    String? merchantKey,
    bool forceBigPayment = false,
    bool forceMonthlyBudget = false,
    bool forceDuplicate = false,
    bool forceMicroSpend = false,
  }) async {
    BudgetConfig config;
    if (budgetConfig != null) {
      config = budgetConfig;
    } else {
      final userSnap = await FirebaseFirestore.instance
          .collection('budgets')
          .doc(userId)
          .get();
      config = userSnap.exists
          ? BudgetConfig.fromDoc(userSnap)
          : BudgetConfig.defaults(userId);
    }

    final bigLimit = config.bigPaymentThreshold;
    final monthlyBudget = config.monthlyBudget;
    final enableMicroSpendReminders = config.enableMicroSpendReminders;
    final microCategories = config.microCategories
        .map((rule) => rule.toMap())
        .toList(growable: false);

    final List<SpendTransaction> txns;
    if (recentTransactions != null) {
      txns = recentTransactions;
    } else {
      final txnSnap = await FirebaseFirestore.instance
          .collection('transactions')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .limit(200)
          .get();
      txns = txnSnap.docs.map(SpendTransaction.fromDoc).toList();
    }

    if (forceBigPayment && bigLimit > 0 && amount > bigLimit) {
      final content = bigPaymentMsg(amount, bigLimit);
      final proceed = await showNudgeSheet(
        context,
        content: content,
        iconColor: const Color(0xFFDB4437),
        icon: Icons.error_outline,
      );

      await saveNudge(
        uid: userId,
        type: 'BIG_PAYMENT',
        amount: amount,
        message: content['message']!,
        action: proceed ? 'proceeded' : 'cancelled',
      );

      if (!proceed) return NudgeCheckResult(proceed: false, blockedBy: 'BIG_PAYMENT');
    }

    double spent = 0;
    final now = DateTime.now();
    for (final t in txns) {
      if (t.createdAt.year == now.year && t.createdAt.month == now.month) {
        spent += t.amount;
      }
    }

    if (forceMonthlyBudget && monthlyBudget > 0) {
      final alreadyExceeded = spent >= monthlyBudget;
      final willExceed = spent + amount > monthlyBudget;
      if (!alreadyExceeded && !willExceed) {
        // Not near or over budget; no monthly budget nudge needed.
      } else {
        final content = alreadyExceeded
            ? monthlyBudgetAlreadyExceededMsg(monthlyBudget, spent, amount)
            : monthlyBudgetMsg(monthlyBudget, spent, amount);
      final proceed = await showNudgeSheet(
        context,
        content: content,
        iconColor: const Color(0xFFF4B400),
        icon: Icons.account_balance_wallet_outlined,
      );

      await saveNudge(
        uid: userId,
        type: 'MONTHLY_BUDGET',
        amount: amount,
        message: content['message']!,
        action: proceed ? 'proceeded' : 'cancelled',
      );

      if (!proceed) return NudgeCheckResult(proceed: false, blockedBy: 'MONTHLY_BUDGET');
      }
    }

    if (forceDuplicate) {
      final key = merchantKey;
      final windowMinutes = config.duplicateWindowMinutes <= 0
          ? 5
          : config.duplicateWindowMinutes;

      var isDup = false;
      if (key != null && key.trim().isNotEmpty) {
        final timeAgo = now.subtract(Duration(minutes: windowMinutes));
        for (final t in txns) {
          if (t.merchantKey == key && t.createdAt.isAfter(timeAgo)) {
            if ((t.amount - amount).abs() <= 1) {
              isDup = true;
              break;
            }
          }
        }
      } else {
        isDup = await isDuplicatePayment(
          merchantKey: receiver,
          amount: amount,
          userId: userId,
          duplicateWindowMinutesOverride: windowMinutes,
        );
      }

      if (isDup && config.enableDuplicateShield) {
        final content = duplicateMsg(receiver, amount);
        final proceed = await showNudgeSheet(
          context,
          content: content,
          iconColor: const Color(0xFFE91E63),
          icon: Icons.content_copy_outlined,
        );

        await saveNudge(
          uid: userId,
          type: 'DUPLICATE_PAYMENT',
          amount: amount,
          message: content['message']!,
          action: proceed ? 'proceeded' : 'cancelled',
        );

        if (!proceed) return NudgeCheckResult(proceed: false, blockedBy: 'DUPLICATE_PAYMENT');
      }
    }

    if (forceMicroSpend && enableMicroSpendReminders && microCategories.isNotEmpty) {
      for (var cat in microCategories) {
        if (!(cat['enabled'] ?? false)) continue;

        final minAmt = (cat['minAmount'] as num?)?.toDouble() ?? 0;
        final maxAmt = (cat['maxAmount'] as num?)?.toDouble() ?? double.infinity;
        final freqThreshold =
            (cat['frequencyThreshold'] as num?)?.toInt() ?? 1;
        final range = (cat['range'] as String?) ?? '';
        final timeWindow = (cat['timeWindow'] as String?) ?? 'day';

        if (amount >= minAmt && amount <= maxAmt) {
          final count = _countMicroSpendsLocal(
            transactions: txns,
            minAmount: minAmt,
            maxAmount: maxAmt,
            timeWindow: timeWindow,
          );
          final threshold = freqThreshold <= 0 ? 1 : freqThreshold;
          final countWithCurrent = count + 1;
          final rangeLabel = range.isNotEmpty
              ? range
              : '₹${minAmt.toStringAsFixed(0)}-₹${maxAmt.toStringAsFixed(0)}';

          if (countWithCurrent >= threshold) {
            final content = microSpendMsg(countWithCurrent, rangeLabel, amount);
            final proceed = await showNudgeSheet(
              context,
              content: content,
              iconColor: const Color(0xFF7B1FA2),
              icon: Icons.timeline_outlined,
            );

            await saveNudge(
              uid: userId,
              type: 'MICRO_SPEND',
              amount: amount,
              message: content['message']!,
              action: proceed ? 'proceeded' : 'cancelled',
            );

            if (!proceed) return NudgeCheckResult(proceed: false, blockedBy: 'MICRO_SPEND');
          }
        }
      }
    }

    return NudgeCheckResult(proceed: true);
  }

  static int _countMicroSpendsLocal({
    required List<SpendTransaction> transactions,
    required double minAmount,
    required double maxAmount,
    required String timeWindow,
  }) {
    int count = 0;
    final now = DateTime.now();

    DateTime? from;
    if (timeWindow == 'day') {
      from = DateTime(now.year, now.month, now.day);
    } else if (timeWindow == 'week') {
      final start = now.subtract(Duration(days: now.weekday - 1));
      from = DateTime(start.year, start.month, start.day);
    } else if (timeWindow == 'month') {
      from = DateTime(now.year, now.month, 1);
    }

    for (final t in transactions) {
      if (t.amount < minAmount || t.amount > maxAmount) continue;
      if (from != null && t.createdAt.isBefore(from)) continue;
      count++;
    }

    return count;
  }
}

class NudgeCheckResult {
  final bool proceed;
  final String? blockedBy;

  NudgeCheckResult({required this.proceed, this.blockedBy});
}

class _AnimatedNudgeSheet extends StatefulWidget {
  final String title;
  final String message;
  final Color iconColor;
  final IconData icon;

  const _AnimatedNudgeSheet({
    required this.title,
    required this.message,
    required this.iconColor,
    required this.icon,
  });

  @override
  State<_AnimatedNudgeSheet> createState() => _AnimatedNudgeSheetState();
}

class _AnimatedNudgeSheetState extends State<_AnimatedNudgeSheet>
    with TickerProviderStateMixin {
  late AnimationController _slideController;
  late AnimationController _pulseController;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();

    _slideController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOutCubic,
    ));

    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(
        parent: _pulseController,
        curve: Curves.elasticOut,
      ),
    );

    _slideController.forward();
    _pulseController.forward();
  }

  @override
  void dispose() {
    _slideController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: _slideAnimation,
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Padding(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 24,
            bottom: MediaQuery.of(context).padding.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 24),
                decoration: BoxDecoration(
                  color: const Color(0xFFDADCE0),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              ScaleTransition(
                scale: _scaleAnimation,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: widget.iconColor.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    widget.icon,
                    color: widget.iconColor,
                    size: 40,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                widget.title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF3C4043),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                widget.message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  color: Color(0xFF5F6368),
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 32),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context, false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF1A73E8),
                        side: const BorderSide(color: Color(0xFFDADCE0)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      child: const Text(
                        "Go back",
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context, true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1A73E8),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      child: const Text(
                        "Continue",
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
