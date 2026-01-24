import 'dart:math';
import 'package:flutter/material.dart';

enum PaymentStatus { success, failed, cancelled }

class PaymentResult {
  final PaymentStatus status;
  final String transactionId;
  final String? errorMessage;
  final double amount;
  final String merchantName;
  final DateTime timestamp;

  PaymentResult({
    required this.status,
    required this.transactionId,
    this.errorMessage,
    required this.amount,
    required this.merchantName,
    required this.timestamp,
  });
}

class PaymentGateway {
  static Future<PaymentResult> simulatePayment({
    required double amount,
    required String merchantName,
    required String userVpa,
    String? note,
  }) async {
    // Simulate network delay
    await Future.delayed(const Duration(seconds: 2));

    // Simulate occasional failures (10% chance)
    final random = Random();
    final shouldFail = random.nextDouble() < 0.1;

    if (shouldFail) {
      return PaymentResult(
        status: PaymentStatus.failed,
        transactionId: '',
        errorMessage: 'Payment failed. Please try again.',
        amount: amount,
        merchantName: merchantName,
        timestamp: DateTime.now(),
      );
    }

    // Generate transaction ID
    final transactionId = 'TXN${DateTime.now().millisecondsSinceEpoch}${random.nextInt(1000)}';

    return PaymentResult(
      status: PaymentStatus.success,
      transactionId: transactionId,
      amount: amount,
      merchantName: merchantName,
      timestamp: DateTime.now(),
    );
  }

  static String generateTransactionId() {
    final random = Random();
    return 'TXN${DateTime.now().millisecondsSinceEpoch}${random.nextInt(10000)}';
  }
}
