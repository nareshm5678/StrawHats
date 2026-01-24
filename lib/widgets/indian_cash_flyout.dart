
import 'package:flutter/material.dart';

class IndianCashFlyout extends StatefulWidget {
  final double amount;
  final VoidCallback? onTap;

  const IndianCashFlyout({
    super.key,
    required this.amount,
    this.onTap,
  });

  @override
  State<IndianCashFlyout> createState() => _IndianCashFlyoutState();
}

class _IndianCashFlyoutState extends State<IndianCashFlyout>
    with TickerProviderStateMixin {
  late AnimationController _flyController;
  late AnimationController _settleController;
  late Animation<Offset> _flyAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();

    _flyController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _settleController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _flyAnimation = Tween<Offset>(
      begin: const Offset(0, -1.5),
      end: const Offset(0, 0),
    ).animate(CurvedAnimation(
      parent: _flyController,
      curve: Curves.elasticOut,
    ));

    _scaleAnimation = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(
        parent: _flyController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOutCubic),
      ),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _flyController,
        curve: const Interval(0.3, 1.0, curve: Curves.easeIn),
      ),
    );

    _flyController.forward().then((_) {
      _settleController.repeat(reverse: true);
    });
  }

  @override
  void dispose() {
    _flyController.dispose();
    _settleController.dispose();
    super.dispose();
  }

  List<DenominationStack> _buildDenominations() {
    final denominations = <int>[2000, 500, 200, 100, 50, 20, 10];
    final stacks = <DenominationStack>[];
    double remaining = widget.amount;

    for (final denom in denominations) {
      final count = (remaining / denom).floor();
      if (count > 0) {
        stacks.add(DenominationStack(value: denom, count: count));
        remaining -= count * denom;
      }
      if (remaining <= 0) break;
    }

    return stacks.take(4).toList();
  }

  @override
  Widget build(BuildContext context) {
    final stacks = _buildDenominations();

    return Positioned(
      top: 120,
      right: 16,
      child: GestureDetector(
        onTap: widget.onTap,
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: SlideTransition(
            position: _flyAnimation,
            child: ScaleTransition(
              scale: _scaleAnimation,
              child: Container(
                constraints: BoxConstraints(maxWidth: 160),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFF4CAF50).withOpacity(0.95),
                      const Color(0xFF2E7D32).withOpacity(0.95),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.account_balance_wallet,
                          color: Colors.white.withOpacity(0.9),
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Cash out',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.9),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ...stacks.map((stack) => _buildStackRow(stack)),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '₹${widget.amount.toStringAsFixed(0)}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStackRow(DenominationStack stack) {
    final colors = {
      2000: const Color(0xFFB71C1C),
      500: const Color(0xFFE65100),
      200: const Color(0xFF1A237E),
      100: const Color(0xFF1B5E20),
      50: const Color(0xFFE91E63),
      20: const Color(0xFF6A1B9A),
      10: const Color(0xFF0288D1),
    };

    final color = colors[stack.value] ?? Colors.grey;
    final count = stack.count > 3 ? 3 : stack.count;

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 18 + (count - 1) * 12,
            height: 12,
            child: Stack(
              clipBehavior: Clip.none,
              children: List.generate(
                count,
                (i) => Positioned(
                  left: i * 12.0,
                  child: Transform.rotate(
                    angle: (i - 1) * 0.08,
                    child: Container(
                      width: 18,
                      height: 10,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(2),
                        border: Border.all(color: Colors.white, width: 0.5),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '×${stack.count}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class DenominationStack {
  final int value;
  final int count;

  DenominationStack({required this.value, required this.count});
}
