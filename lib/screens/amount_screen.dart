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
  final _rand = Random();

  bool get isValidAmount {
    final v = double.tryParse(amountController.text);
    return v != null && v > 0;
  }

  @override
  void dispose() {
    amountController.dispose();
    super.dispose();
  }

  /* --------------------------------------------------
      🔔 VIBRATION
  -------------------------------------------------- */
  Future<void> vibrateNudge() async {
    if (await Vibration.hasVibrator()) {
      Vibration.vibrate(pattern: [0, 550, 80, 550]);
      Vibration.vibrate(intensities: [0, 1000, 0, 2000]);
    }
  }

  /* --------------------------------------------------
      🎨 CUSTOM NUDGE MESSAGES
  -------------------------------------------------- */
  String bigPaymentMsg(double amt, double limit) => [
        "Whoa ₹$amt is a big one! Your limit is ₹$limit.",
        "Big spend detected! Want to double-check?",
        "That payment is flexing a bit ",
      ][_rand.nextInt(3)];

  String monthlyBudgetMsg(double budget) => [
        "Careful! This may exceed your ₹$budget budget.",
        "Your wallet says: pause ",
        "Budget alert! Things might tip over.",
      ][_rand.nextInt(3)];

  String duplicateMsg() => [
        "Déjà vu? This feels familiar.",
        "Same receiver, same amount ",
        "Possible duplicate spotted ",
      ][_rand.nextInt(3)];

  String microSpendMsg(int count, String range) => [
        "$count payments already in $range ",
        "Small spends add up ",
        "Another one? That’s $count now!",
      ][_rand.nextInt(3)];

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
      'action': action, // proceeded / cancelled
      'createdAt': Timestamp.now(),
    });
  }

  /* --------------------------------------------------
      ⚠️ ALERT BOTTOM SHEET
  -------------------------------------------------- */
  Future<bool> showNudgeSheet(String title, String message) async {
    await vibrateNudge();

    final res = await showModalBottomSheet<bool>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text("Cancel"),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text("Proceed"),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 50),
            ],
          ),
        );
      },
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
    if (!userSnap.exists) return;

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
      final msg = bigPaymentMsg(amount, bigLimit);
      final proceed = await showNudgeSheet("Large Payment", msg);

      await saveNudge(
        uid: uid,
        type: 'BIG_PAYMENT',
        amount: amount,
        message: msg,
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
      final msg = monthlyBudgetMsg(monthlyBudget);
      final proceed = await showNudgeSheet("Budget Alert", msg);

      await saveNudge(
        uid: uid,
        type: 'MONTHLY_BUDGET',
        amount: amount,
        message: msg,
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
      final msg = duplicateMsg();
      final proceed = await showNudgeSheet("Duplicate Payment", msg);

      await saveNudge(
        uid: uid,
        type: 'DUPLICATE_PAYMENT',
        amount: amount,
        message: msg,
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
            final msg = microSpendMsg(count + 1, range);
            final proceed = await showNudgeSheet("Micro Payment Alert", msg);

            await saveNudge(
              uid: uid,
              type: 'MICRO_SPEND',
              amount: amount,
              message: msg,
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
    return Scaffold(
      appBar: AppBar(title: Text("Pay ${widget.receiver}")),
      body: Column(
        children: [
          const SizedBox(height: 40),
          TextField(
            controller: amountController,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 48),
            decoration: const InputDecoration(prefixText: "₹"),
            onChanged: (_) => setState(() {}),
          ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: ElevatedButton(
              onPressed: isValidAmount ? handleNext : null,
              child: const Text("Next"),
            ),
          ),
          SizedBox(height: 50)
        ],
      ),
    );
  }
}
