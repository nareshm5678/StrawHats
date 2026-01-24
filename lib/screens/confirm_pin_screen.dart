import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'success_screen.dart';

class ConfirmPinScreen extends StatefulWidget {
  final String receiver;
  final String amount;

  const ConfirmPinScreen({
    super.key,
    required this.receiver,
    required this.amount,
  });

  @override
  State<ConfirmPinScreen> createState() => _ConfirmPinScreenState();
}

class _ConfirmPinScreenState extends State<ConfirmPinScreen>
    with TickerProviderStateMixin {
  String pin = "";
  bool isProcessing = false;

  // Shake animation
  late AnimationController _shakeController;
  late Animation<double> _shakeAnimation;

  // Fade animation
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();

    // Shake controller
    _shakeController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );

    _shakeAnimation = Tween<double>(begin: 0, end: 12).animate(
      CurvedAnimation(parent: _shakeController, curve: Curves.elasticIn),
    );

    // Fade controller
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeIn,
    );

    // Start fade animation
    _fadeController.forward();
  }

  @override
  void dispose() {
    _shakeController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  void addPin(String v) {
    if (pin.length < 4 && !isProcessing) {
      HapticFeedback.lightImpact();
      setState(() => pin += v);

      if (pin.length == 4) {
        setState(() => isProcessing = true);

        // Simulate PIN verification
        Future.delayed(const Duration(milliseconds: 600), () {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => SuccessScreen(
                receiver: widget.receiver,
                amount: widget.amount,
              ),
            ),
          );
        });
      }
    }
  }

  void removePin() {
    if (pin.isNotEmpty && !isProcessing) {
      HapticFeedback.selectionClick();
      setState(() => pin = pin.substring(0, pin.length - 1));
    }
  }

  @override
  Widget build(BuildContext context) {
    final initial = widget.receiver[0].toUpperCase();

    return FadeTransition(
      opacity: _fadeAnimation,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.close, color: Color(0xFF3C4043)),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 24),

              // Avatar
              Container(
                width: 64,
                height: 64,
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
                      fontSize: 28,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              Text(
                widget.receiver,
                style: const TextStyle(
                  fontSize: 18,
                  color: Color(0xFF3C4043),
                ),
              ),

              const SizedBox(height: 8),

              Text(
                '₹${widget.amount}',
                style: const TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.w300,
                  color: Color(0xFF3C4043),
                ),
              ),

              const SizedBox(height: 40),

              const Text(
                'Enter UPI PIN',
                style: TextStyle(fontSize: 16, color: Color(0xFF5F6368)),
              ),

              const SizedBox(height: 20),

              // PIN dots with shake
              AnimatedBuilder(
                animation: _shakeAnimation,
                builder: (context, child) {
                  return Transform.translate(
                    offset: Offset(_shakeAnimation.value, 0),
                    child: child,
                  );
                },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    4,
                    (i) => Container(
                      margin: const EdgeInsets.symmetric(horizontal: 8),
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: i < pin.length
                            ? const Color(0xFF1A73E8)
                            : const Color(0xFFE8EAED),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Verifying
              SizedBox(
                height: 20,
                child: isProcessing
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          SizedBox(width: 8),
                          Text('Verifying...'),
                        ],
                      )
                    : const SizedBox(),
              ),

              const Spacer(),

              // Number pad
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    for (int row = 0; row < 3; row++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            for (int col = 1; col <= 3; col++)
                              _buildNumberButton((row * 3 + col).toString()),
                          ],
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          const SizedBox(width: 72, height: 72),
                          _buildNumberButton('0'),
                          _buildBackspaceButton(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNumberButton(String number) {
    return InkWell(
      onTap: isProcessing ? null : () => addPin(number),
      customBorder: const CircleBorder(),
      child: Container(
        width: 72,
        height: 72,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFFE8EAED)),
        ),
        child: Text(
          number,
          style: const TextStyle(fontSize: 28),
        ),
      ),
    );
  }

  Widget _buildBackspaceButton() {
    return InkWell(
      onTap: isProcessing ? null : removePin,
      customBorder: const CircleBorder(),
      child: const SizedBox(
        width: 72,
        height: 72,
        child: Icon(Icons.backspace_outlined),
      ),
    );
  }

  Color _getColorForInitial(String initial) {
    final colors = [
      const Color(0xFF1A73E8),
      const Color(0xFF0F9D58),
      const Color(0xFFF4B400),
      const Color(0xFFDB4437),
      const Color(0xFF7B1FA2),
      const Color(0xFFE91E63),
    ];
    return colors[initial.codeUnitAt(0) % colors.length];
  }
}
