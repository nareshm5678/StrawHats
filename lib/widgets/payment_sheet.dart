import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/payment_gateway.dart';
import '../core/nudge_service.dart';

class PaymentSheet extends StatefulWidget {
  final double amount;
  final String merchantName;
  final String userVpa;
  final String? note;
  final Function(PaymentResult) onComplete;

  const PaymentSheet({
    super.key,
    required this.amount,
    required this.merchantName,
    required this.userVpa,
    this.note,
    required this.onComplete,
  });

  @override
  State<PaymentSheet> createState() => _PaymentSheetState();
}

class _PaymentSheetState extends State<PaymentSheet>
    with TickerProviderStateMixin {
  bool _isProcessing = false;
  bool _showNudges = true;
  late AnimationController _pulseController;
  late AnimationController _slideController;
  late Animation<double> _pulseAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.2),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _slideController, curve: Curves.easeOut));
    _pulseController.repeat(reverse: true);
    _slideController.forward();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _slideController.dispose();
    super.dispose();
  }

  Future<void> _processPayment() async {
    setState(() => _isProcessing = true);
    
    final result = await PaymentGateway.simulatePayment(
      amount: widget.amount,
      merchantName: widget.merchantName,
      userVpa: widget.userVpa,
      note: widget.note,
    );

    if (mounted) {
      setState(() => _isProcessing = false);
      widget.onComplete(result);
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final nudges = NudgeService.generateNudges(
      amount: widget.amount,
      limit: 5000, // Example limit
      monthlyBudget: 20000, // Example budget
      isDuplicate: false,
      microSpendCount: 3,
      isUnusualTime: DateTime.now().hour > 22 || DateTime.now().hour < 6,
    );

    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFFFF6EF),
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 5,
              margin: const EdgeInsets.only(top: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFE0C7B4),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(height: 24),
            
            // Animated Header
            SlideTransition(
              position: _slideAnimation,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [const Color(0xFF0F3D3E), const Color(0xFF1B5E5F)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF0F3D3E).withOpacity(0.2),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          AnimatedBuilder(
                            animation: _pulseAnimation,
                            builder: (context, child) {
                              return Transform.scale(
                                scale: _pulseAnimation.value,
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: const Icon(
                                    Icons.account_balance_wallet_outlined,
                                    size: 48,
                                    color: Colors.white,
                                  ),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Payment Confirmation',
                            style: GoogleFonts.spaceGrotesk(
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Review your payment details',
                            style: GoogleFonts.manrope(
                              fontSize: 14,
                              color: Colors.white.withOpacity(0.9),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    
                    // Payment Details
                    _buildPaymentDetails(),
                    const SizedBox(height: 20),
                    
                    // Nudges Section
                    if (_showNudges && nudges.isNotEmpty) ...[
                      _buildNudgesSection(nudges),
                      const SizedBox(height: 20),
                    ],
                    
                    // Action Buttons
                    _buildActionButtons(),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentDetails() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE0C7B4)),
      ),
      child: Column(
        children: [
          _buildDetailRow('Merchant', widget.merchantName, Icons.store_outlined),
          const Divider(height: 20, color: Color(0xFFF3E6DA)),
          _buildDetailRow('Amount', '₹${widget.amount.toStringAsFixed(2)}', 
                          Icons.currency_rupee_outlined, 
                          isAmount: true),
          if (widget.note != null && widget.note!.isNotEmpty) ...[
            const Divider(height: 20, color: Color(0xFFF3E6DA)),
            _buildDetailRow('Note', widget.note!, Icons.note_outlined),
          ],
          const Divider(height: 20, color: Color(0xFFF3E6DA)),
          _buildDetailRow('From', widget.userVpa, Icons.account_balance_outlined),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, IconData icon, {bool isAmount = false}) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFFF3E6DA),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 18, color: const Color(0xFF0F3D3E)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.manrope(
                  fontSize: 12,
                  color: const Color(0xFF1B1F24).withOpacity(0.6),
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                value,
                style: GoogleFonts.manrope(
                  fontSize: isAmount ? 18 : 14,
                  fontWeight: isAmount ? FontWeight.w700 : FontWeight.w600,
                  color: const Color(0xFF1B1F24),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNudgesSection(List<NudgeMessage> nudges) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.lightbulb_outline_rounded, 
                  color: const Color(0xFFF4B860), size: 20),
            const SizedBox(width: 8),
            Text(
              'Smart Insights',
              style: GoogleFonts.spaceGrotesk(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF1B1F24),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...nudges.map((nudge) => _buildNudgeCard(nudge)).toList(),
      ],
    );
  }

  Widget _buildNudgeCard(NudgeMessage nudge) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: nudge.color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: nudge.color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: nudge.color.withOpacity(0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(nudge.icon, color: nudge.color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              nudge.message,
              style: GoogleFonts.manrope(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF1B1F24),
              ),
            ),
          ),
          if (nudge.actionText != null)
            TextButton(
              onPressed: () {
                // Handle nudge action
              },
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                nudge.actionText!,
                style: GoogleFonts.manrope(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: nudge.color,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _isProcessing ? null : _processPayment,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F3D3E),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 0,
            ),
            child: _isProcessing
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Processing...',
                        style: GoogleFonts.manrope(fontWeight: FontWeight.w600),
                      ),
                    ],
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.lock_outline_rounded, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        'Pay Securely',
                        style: GoogleFonts.manrope(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: TextButton(
            onPressed: () => Navigator.of(context).pop(),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: Text(
              'Cancel',
              style: GoogleFonts.manrope(
                fontWeight: FontWeight.w600,
                color: const Color(0xFF1B1F24).withOpacity(0.7),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
