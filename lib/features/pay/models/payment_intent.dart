class PaymentIntent {
  const PaymentIntent({
    required this.merchantName,
    required this.vpa,
    required this.amount,
    this.note,
  });

  final String merchantName;
  final String vpa;
  final double amount;
  final String? note;
}
