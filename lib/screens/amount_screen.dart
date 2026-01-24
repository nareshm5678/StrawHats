import 'dart:math';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:vibration/vibration.dart';
import 'confirm_pin_screen.dart';
import '../utils/duplicate_payment_checker.dart';

class AmountScreen extends StatefulWidget {
  final String receiver;

  const AmountScreen({super.key, required this.receiver});

  @override
  State<AmountScreen> createState() => _AmountScreenState();
}

class _AmountScreenState extends State<AmountScreen> {
  final TextEditingController amountController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  final _rand = Random();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  bool get isValidAmount {
    final v = double.tryParse(amountController.text);
    return v != null && v > 0;
  }

  @override
  void dispose() {
    amountController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  /* --------------------------------------------------
      🔔 VIBRATION
  -------------------------------------------------- */
  Future<void> vibrateNudge() async {
    if (await Vibration.hasVibrator()) {
      Vibration.vibrate(pattern: [0, 100, 50, 100]);
    }
  }

  /* --------------------------------------------------
      🎨 CUSTOM NUDGE MESSAGES
  -------------------------------------------------- */
  Map<String, String> bigPaymentMsg(double amt, double limit) {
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

  Map<String, String> monthlyBudgetMsg(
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

  Map<String, String> duplicateMsg(String receiver, double amount) {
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

  Map<String, String> microSpendMsg(int count, String range, double amount) {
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

  String _ordinal(int number) {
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

  /* --------------------------------------------------
      💾 SAVE NUDGE (APPEND ONLY)
  -------------------------------------------------- */
  Future<void> saveNudge({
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

  /* --------------------------------------------------
      ⚠️ ANIMATED ALERT BOTTOM SHEET
  -------------------------------------------------- */
  Future<bool> showNudgeSheet(
      Map<String, String> content, Color iconColor, IconData icon) async {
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

  /* --------------------------------------------------
      ▶️ MICRO-SPEND COUNT
  -------------------------------------------------- */
  Future<int> countMicroSpends({
    required String userId,
    required String timeWindow,
  }) async {
    final txnSnap = await FirebaseFirestore.instance
        .collection('transactions')
        .where('userId', isEqualTo: userId)
        .get();

    int count = 0;
    final now = DateTime.now();

    for (var d in txnSnap.docs) {
      final ts = d['date'];
      if (ts is Timestamp) {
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
    }

    return count;
  }

  /* --------------------------------------------------
      ▶️ MAIN FLOW
  -------------------------------------------------- */
  Future<void> handleNext() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final amount = double.parse(amountController.text);

    // Fetch user budget + micro categories
    final userSnap =
        await FirebaseFirestore.instance.collection('budgets').doc(uid).get();
    if (!userSnap.exists) {
      // No budget set, proceed to PIN
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ConfirmPinScreen(
            receiver: widget.receiver,
            amount: amountController.text,
          ),
        ),
      );
      return;
    }

    final data = userSnap.data()!;
    final bigLimit = (data['bigPaymentThreshold'] ?? 0).toDouble();
    final monthlyBudget = (data['monthlyBudget'] ?? 0).toDouble();
    final enableMicroSpendReminders =
        data['enableMicroSpendReminders'] ?? false;
    final microCategories = (data['microCategories'] as List<dynamic>?)
            ?.map((e) => e as Map<String, dynamic>)
            .toList() ??
        [];

    // 🔍 User transactions
    final txnSnap = await FirebaseFirestore.instance
        .collection('transactions')
        .where('userId', isEqualTo: uid)
        .get();

    /* -------- BIG PAYMENT -------- */
    if (bigLimit > 0 && amount > bigLimit) {
      final content = bigPaymentMsg(amount, bigLimit);
      final proceed = await showNudgeSheet(
        content,
        const Color(0xFFDB4437),
        Icons.error_outline,
      );

      await saveNudge(
        uid: uid,
        type: 'BIG_PAYMENT',
        amount: amount,
        message: content['message']!,
        action: proceed ? 'proceeded' : 'cancelled',
      );

      if (!proceed) return;
    }

    /* -------- MONTHLY BUDGET -------- */
    double spent = 0;
    final now = DateTime.now();
    for (var d in txnSnap.docs) {
      final ts = d['date'];
      if (ts is Timestamp) {
        final dt = ts.toDate();
        if (dt.year == now.year && dt.month == now.month) {
          spent += (d['amount'] as num).toDouble();
        }
      }
    }

    if (monthlyBudget > 0 && spent + amount > monthlyBudget) {
      final content = monthlyBudgetMsg(monthlyBudget, spent, amount);
      final proceed = await showNudgeSheet(
        content,
        const Color(0xFFF4B400),
        Icons.account_balance_wallet_outlined,
      );

      await saveNudge(
        uid: uid,
        type: 'MONTHLY_BUDGET',
        amount: amount,
        message: content['message']!,
        action: proceed ? 'proceeded' : 'cancelled',
      );

      if (!proceed) return;
    }

    /* -------- DUPLICATE -------- */
    final isDup = await isDuplicatePayment(
      receiver: widget.receiver,
      amount: amount,
      userId: uid,
    );

    if (isDup) {
      final content = duplicateMsg(widget.receiver, amount);
      final proceed = await showNudgeSheet(
        content,
        const Color(0xFFE91E63),
        Icons.content_copy_outlined,
      );

      await saveNudge(
        uid: uid,
        type: 'DUPLICATE_PAYMENT',
        amount: amount,
        message: content['message']!,
        action: proceed ? 'proceeded' : 'cancelled',
      );

      if (!proceed) return;
    }

    /* -------- MICRO-SPEND REMINDERS -------- */
    if (enableMicroSpendReminders && microCategories.isNotEmpty) {
      for (var cat in microCategories) {
        if (!(cat['enabled'] ?? false)) continue;

        final minAmt = (cat['minAmount'] ?? 0).toDouble();
        final maxAmt = (cat['maxAmount'] ?? double.infinity).toDouble();
        final freqThreshold = cat['frequencyThreshold'] ?? 1;
        final range = cat['range'] ?? '';
        final timeWindow = cat['timeWindow'] ?? 'day';

        if (amount >= minAmt && amount <= maxAmt) {
          final count = await countMicroSpends(
            userId: uid,
            timeWindow: timeWindow,
          );

          if (count >= freqThreshold) {
            final content = microSpendMsg(count, range, amount);
            final proceed = await showNudgeSheet(
              content,
              const Color(0xFF7B1FA2),
              Icons.timeline_outlined,
            );

            await saveNudge(
              uid: uid,
              type: 'MICRO_SPEND',
              amount: amount,
              message: content['message']!,
              action: proceed ? 'proceeded' : 'cancelled',
            );

            if (!proceed) return;
          }
        }
      }
    }

    /* -------- SUCCESS -------- */
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ConfirmPinScreen(
          receiver: widget.receiver,
          amount: amountController.text,
        ),
      ),
    );
  }

  /* --------------------------------------------------
      🧱 UI
  -------------------------------------------------- */
  @override
  Widget build(BuildContext context) {
    final initial = widget.receiver[0].toUpperCase();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF3C4043)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Pay',
          style: TextStyle(
            color: Color(0xFF3C4043),
            fontSize: 20,
            fontWeight: FontWeight.w400,
          ),
        ),
      ),
      body: Column(
        children: [
          const SizedBox(height: 24),

          // Recipient Info
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFF8F9FA),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        _getColorForInitial(initial),
                        _getColorForInitial(initial).withOpacity(0.7),
                      ],
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      initial,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Paying',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF5F6368),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.receiver,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF3C4043),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 48),

          // Amount Input
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        '₹',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w400,
                          color: amountController.text.isEmpty
                              ? const Color(0xFF5F6368).withOpacity(0.4)
                              : const Color(0xFF3C4043),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: IntrinsicWidth(
                        child: TextField(
                          controller: amountController,
                          focusNode: _focusNode,
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 56,
                            fontWeight: FontWeight.w300,
                            color: Color(0xFF3C4043),
                            letterSpacing: -1,
                          ),
                          decoration: InputDecoration(
                            hintText: '0',
                            hintStyle: TextStyle(
                              fontSize: 56,
                              fontWeight: FontWeight.w300,
                              color: const Color(0xFF5F6368).withOpacity(0.3),
                            ),
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.zero,
                            isDense: true,
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (amountController.text.isNotEmpty && isValidAmount)
                  Text(
                    _convertToWords(amountController.text),
                    style: TextStyle(
                      fontSize: 14,
                      color: const Color(0xFF5F6368).withOpacity(0.8),
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 32),

          // Quick Amount Buttons
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                _quickAmountChip('100'),
                _quickAmountChip('500'),
                _quickAmountChip('1000'),
                _quickAmountChip('2000'),
              ],
            ),
          ),

          const Spacer(),

          // Next Button
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: isValidAmount ? handleNext : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1A73E8),
                  disabledBackgroundColor: const Color(0xFFE8EAED),
                  foregroundColor: Colors.white,
                  disabledForegroundColor:
                      const Color(0xFF5F6368).withOpacity(0.4),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                child: const Text(
                  'Proceed to Pay',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(height: MediaQuery.of(context).padding.bottom + 8),
        ],
      ),
    );
  }

  Widget _quickAmountChip(String amount) {
    return InkWell(
      onTap: () {
        amountController.text = amount;
        setState(() {});
      },
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFFDADCE0)),
          borderRadius: BorderRadius.circular(20),
          color: Colors.white,
        ),
        child: Text(
          '₹$amount',
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Color(0xFF3C4043),
          ),
        ),
      ),
    );
  }

  Color _getColorForInitial(String initial) {
    final colors = [
      const Color(0xFF1A73E8), // Blue
      const Color(0xFF0F9D58), // Green
      const Color(0xFFF4B400), // Yellow
      const Color(0xFFDB4437), // Red
      const Color(0xFF7B1FA2), // Purple
      const Color(0xFFE91E63), // Pink
    ];

    final index = initial.codeUnitAt(0) % colors.length;
    return colors[index];
  }

  String _convertToWords(String amount) {
    final num = double.tryParse(amount);
    if (num == null) return '';

    if (num >= 100000) {
      return '${(num / 100000).toStringAsFixed(num % 100000 == 0 ? 0 : 1)} lakh';
    } else if (num >= 1000) {
      return '${(num / 1000).toStringAsFixed(num % 1000 == 0 ? 0 : 1)} thousand';
    }
    return '';
  }
}

/* --------------------------------------------------
    📱 ANIMATED NUDGE SHEET WIDGET
-------------------------------------------------- */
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
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle bar
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 24),
                decoration: BoxDecoration(
                  color: const Color(0xFFDADCE0),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // Animated icon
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

              // Title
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

              // Message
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

              // Buttons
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
              SizedBox(height: MediaQuery.of(context).padding.bottom + 8),
            ],
          ),
        ),
      ),
    );
  }
}
