import 'dart:math';
import 'package:flutter/material.dart';

enum NudgeType {
  bigPayment,
  monthlyBudget,
  duplicate,
  microSpend,
  unusualTime,
  streak,
}

class NudgeMessage {
  final String message;
  final NudgeType type;
  final IconData icon;
  final Color color;
  final String? actionText;

  NudgeMessage({
    required this.message,
    required this.type,
    required this.icon,
    required this.color,
    this.actionText,
  });
}

class NudgeService {
  static final Random _rand = Random();

  static String bigPaymentMsg(double amt, double limit) => [
        "Whoa 😮 ₹$amt is a big one! Your limit is ₹$limit.",
        "Big spend detected 💸 Want to double-check?",
        "That payment is flexing a bit 👀",
        "Hold up! 🛑 That's ₹${(amt - limit).toStringAsFixed(0)} over your usual!",
        "Are you sure about this? 💭 ₹$amt feels high.",
      ][_rand.nextInt(5)];

  static String monthlyBudgetMsg(double budget) => [
        "Careful 🚦 This may exceed your ₹$budget budget.",
        "Your wallet says: pause 🧠",
        "Budget alert 📊 Things might tip over.",
        "Warning! ⚠️ Budget breach incoming!",
        "Budget getting tight 💸 Consider holding off.",
      ][_rand.nextInt(5)];

  static String duplicateMsg() => [
        "Déjà vu? 🤔 This feels familiar.",
        "Same receiver, same amount 👀",
        "Possible duplicate spotted 🚨",
        "Wait! Did you just pay this? 🔄",
        "Duplicate detected! 🛑 Check this twice.",
      ][_rand.nextInt(5)];

  static String microSpendMsg(int count, String range) => [
        "$count payments already in $range 🐜",
        "Small spends add up 😬",
        "Another one? That's $count now!",
        "Micro-spending spree alert! 🛍️",
        "Tiny purchases, big impact 💰",
      ][_rand.nextInt(5)];

  static String unusualTimeMsg() => [
        "Late night spending? 🌙 Consider tomorrow.",
        "Unusual hour alert ⏰ Think twice.",
        "Midnight munchies spending? 🍕",
        "Early bird expense? 🐦 Just checking!",
      ][_rand.nextInt(4)];

  static String streakMsg(int days) => [
        "🔥 $days days streak! Keep it up!",
        "On fire! 🔥 $days days of mindful spending!",
        "Streak master! 🏆 $days days and counting!",
        "$days days strong! 💪 You're crushing it!",
      ][_rand.nextInt(4)];

  static List<NudgeMessage> generateNudges({
    double? amount,
    double? limit,
    double? monthlyBudget,
    bool? isDuplicate,
    int? microSpendCount,
    String? microSpendRange,
    bool? isUnusualTime,
    int? streakDays,
  }) {
    final nudges = <NudgeMessage>[];

    if (amount != null && limit != null && amount > limit) {
      nudges.add(NudgeMessage(
        message: bigPaymentMsg(amount, limit),
        type: NudgeType.bigPayment,
        icon: Icons.warning_amber_rounded,
        color: Colors.orange,
        actionText: 'Review',
      ));
    }

    if (monthlyBudget != null && amount != null && amount > monthlyBudget * 0.8) {
      nudges.add(NudgeMessage(
        message: monthlyBudgetMsg(monthlyBudget),
        type: NudgeType.monthlyBudget,
        icon: Icons.account_balance_wallet_outlined,
        color: Colors.red,
        actionText: 'Check Budget',
      ));
    }

    if (isDuplicate == true) {
      nudges.add(NudgeMessage(
        message: duplicateMsg(),
        type: NudgeType.duplicate,
        icon: Icons.refresh_rounded,
        color: Colors.purple,
        actionText: 'Cancel',
      ));
    }

    if (microSpendCount != null && microSpendCount > 5) {
      nudges.add(NudgeMessage(
        message: microSpendMsg(microSpendCount, microSpendRange ?? 'today'),
        type: NudgeType.microSpend,
        icon: Icons.shopping_cart_outlined,
        color: Colors.blue,
        actionText: 'View All',
      ));
    }

    if (isUnusualTime == true) {
      nudges.add(NudgeMessage(
        message: unusualTimeMsg(),
        type: NudgeType.unusualTime,
        icon: Icons.access_time_rounded,
        color: Colors.indigo,
        actionText: 'Schedule',
      ));
    }

    if (streakDays != null && streakDays > 0) {
      nudges.add(NudgeMessage(
        message: streakMsg(streakDays),
        type: NudgeType.streak,
        icon: Icons.local_fire_department_rounded,
        color: Colors.green,
        actionText: 'Keep Going',
      ));
    }

    return nudges;
  }

  static NudgeMessage getRandomEncouragement() {
    final messages = [
      "You're doing great! 🌟",
      "Mindful spending champion! 🏆",
      "Budget ninja! 🥷",
      "Financial wisdom level up! 📈",
      "Keep crushing those goals! 💪",
      "Smart money moves! 🧠💰",
    ];
    
    return NudgeMessage(
      message: messages[_rand.nextInt(messages.length)],
      type: NudgeType.streak,
      icon: Icons.emoji_events_rounded,
      color: Colors.green,
    );
  }
}
