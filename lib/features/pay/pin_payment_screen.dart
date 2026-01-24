import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../data/models/spend_category.dart';
import '../../data/models/spend_transaction.dart';
import 'models/payment_intent.dart';
import 'payment_complete_screen.dart';

class PinPaymentScreen extends StatefulWidget {
  const PinPaymentScreen({
    super.key,
    required this.intent,
    required this.category,
    required this.pendingTransaction,
  });

  final PaymentIntent intent;
  final SpendCategory category;
  final SpendTransaction pendingTransaction;

  @override
  State<PinPaymentScreen> createState() => _PinPaymentScreenState();
}

class _PinPaymentScreenState extends State<PinPaymentScreen> {
  final _pin = <int>[];
  bool _processing = false;
  String? _error;

  static const int _pinLength = 4;
  static const String _demoPin = '1234';

  Future<void> _submitIfComplete() async {
    if (_pin.length != _pinLength || _processing) return;

    setState(() {
      _processing = true;
      _error = null;
    });

    final entered = _pin.join();

    // Simulate gateway verification
    await Future.delayed(const Duration(milliseconds: 800));

    if (entered != _demoPin) {
      if (!mounted) return;
      setState(() {
        _processing = false;
        _error = 'Incorrect PIN. Try again.';
        _pin.clear();
      });
      return;
    }

    // Simulate network / gateway processing
    await Future.delayed(const Duration(milliseconds: 1200));

    final bootstrap = AppScope.of(context);

    // 7% chance to fail (virtual)
    final shouldFail = Random().nextDouble() < 0.07;
    final status = shouldFail ? TransactionStatus.failed : TransactionStatus.success;

    final updated = widget.pendingTransaction.copyWith(
      status: status,
    );

    await bootstrap.transactionsRepository.updateTransaction(updated);

    if (!mounted) return;

    setState(() => _processing = false);

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => PaymentCompleteScreen(
          transaction: updated,
          category: widget.category,
        ),
      ),
    );
  }

  void _addDigit(int d) {
    if (_processing) return;
    if (_pin.length >= _pinLength) return;
    setState(() {
      _pin.add(d);
      _error = null;
    });
    unawaited(_submitIfComplete());
  }

  void _backspace() {
    if (_processing) return;
    if (_pin.isEmpty) return;
    setState(() {
      _pin.removeLast();
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Enter PIN'),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        gradient: LinearGradient(
                          colors: [
                            theme.colorScheme.primary.withOpacity(0.08),
                            theme.colorScheme.secondary.withOpacity(0.04),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        border: Border.all(
                          color: theme.colorScheme.outline.withOpacity(0.2),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                              Icons.lock_outline_rounded,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.intent.merchantName,
                                  style: theme.textTheme.titleMedium,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '₹${widget.intent.amount.toStringAsFixed(2)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                                if (widget.intent.note != null &&
                                    widget.intent.note!.trim().isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    widget.intent.note!.trim(),
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurface.withOpacity(0.65),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Center(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: List.generate(
                          _pinLength,
                          (i) => Container(
                            width: 14,
                            height: 14,
                            margin: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: i < _pin.length
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.outline.withOpacity(0.35),
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 16),
                      Center(
                        child: Text(
                          _error!,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.error,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                    if (_processing) ...[
                      const SizedBox(height: 18),
                      const Center(
                        child: SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.4),
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    _Keypad(
                      onDigit: _addDigit,
                      onBackspace: _backspace,
                      disabled: _processing,
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: Text(
                        'Demo PIN: $_demoPin',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface.withOpacity(0.5),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Keypad extends StatelessWidget {
  const _Keypad({
    required this.onDigit,
    required this.onBackspace,
    required this.disabled,
  });

  final void Function(int) onDigit;
  final VoidCallback onBackspace;
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    Widget key({int? digit, IconData? icon, VoidCallback? onTap}) {
      return SizedBox(
        height: 64,
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: disabled ? null : onTap,
            child: Center(
              child: digit != null
                  ? Text(
                      '$digit',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    )
                  : Icon(icon, color: theme.colorScheme.onSurface),
            ),
          ),
        ),
      );
    }

    final items = <Widget>[];
    for (var i = 1; i <= 9; i++) {
      items.add(key(digit: i, onTap: () => onDigit(i)));
    }
    items.add(const SizedBox.shrink());
    items.add(key(digit: 0, onTap: () => onDigit(0)));
    items.add(key(icon: Icons.backspace_outlined, onTap: onBackspace));

    return GridView.count(
      crossAxisCount: 3,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: items,
    );
  }
}
