import 'package:flutter/material.dart';
import 'home_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:math' as math;

class SuccessScreen extends StatefulWidget {
  final String receiver;
  final String amount;

  const SuccessScreen({
    super.key,
    required this.receiver,
    required this.amount,
  });

  @override
  State<SuccessScreen> createState() => _SuccessScreenState();
}

class _SuccessScreenState extends State<SuccessScreen>
    with TickerProviderStateMixin {
  late AnimationController _checkController;
  late AnimationController _scaleController;
  late AnimationController _confettiController;
  late Animation<double> _checkAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();

    // Check mark animation
    _checkController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _checkAnimation = CurvedAnimation(
      parent: _checkController,
      curve: Curves.easeInOut,
    );

    // Scale animation
    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _scaleAnimation = CurvedAnimation(
      parent: _scaleController,
      curve: Curves.elasticOut,
    );

    // Confetti animation
    _confettiController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );

    // Start animations
    Future.delayed(const Duration(milliseconds: 100), () {
      _scaleController.forward();
      _checkController.forward();
      _confettiController.forward();
    });
  }

  @override
  void dispose() {
    _checkController.dispose();
    _scaleController.dispose();
    _confettiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // Confetti particles
          AnimatedBuilder(
            animation: _confettiController,
            builder: (context, child) {
              return CustomPaint(
                painter: ConfettiPainter(_confettiController.value),
                size: Size.infinite,
              );
            },
          ),

          // Main content
          SafeArea(
            child: Column(
              children: [
                const Spacer(),

                // Success icon with animation
                ScaleTransition(
                  scale: _scaleAnimation,
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF0F9D58).withOpacity(0.1),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Animated checkmark
                        AnimatedBuilder(
                          animation: _checkAnimation,
                          builder: (context, child) {
                            return CustomPaint(
                              size: const Size(60, 60),
                              painter: CheckMarkPainter(
                                progress: _checkAnimation.value,
                                color: const Color(0xFF0F9D58),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 32),

                // Success message
                FadeTransition(
                  opacity: _scaleAnimation,
                  child: Column(
                    children: [
                      const Text(
                        'Payment successful',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w400,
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
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'to ${widget.receiver}',
                        style: TextStyle(
                          fontSize: 16,
                          color: const Color(0xFF5F6368).withOpacity(0.8),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 48),

                // Transaction details card
                FadeTransition(
                  opacity: _scaleAnimation,
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 24),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8F9FA),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        _buildDetailRow(
                          'Transaction ID',
                          'TXN${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
                        ),
                        const SizedBox(height: 12),
                        _buildDetailRow(
                          'Date & Time',
                          _formatDateTime(DateTime.now()),
                        ),
                        const SizedBox(height: 12),
                        _buildDetailRow(
                          'Status',
                          'Completed',
                          valueColor: const Color(0xFF0F9D58),
                        ),
                      ],
                    ),
                  ),
                ),

                const Spacer(),

                // Action buttons
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: () async {
                            final userId =
                                FirebaseAuth.instance.currentUser!.uid;

                            final userRef = FirebaseFirestore.instance
                                .collection('users')
                                .doc(userId);
                            FirebaseFirestore.instance
                                .collection('transactions')
                                .add({
                              'receiver': widget.receiver,
                              'userId': userId,
                              'amount': int.parse(widget.amount),
                              'date': Timestamp.now(),
                            });

                            await userRef.update({
                              'spent': FieldValue.increment(
                                  int.parse(widget.amount)),
                            });

                            Navigator.pushAndRemoveUntil(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const HomeScreen()),
                              (route) => false,
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1A73E8),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),
                          child: const Text(
                            'Done',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextButton.icon(
                        onPressed: () {
                          // Share receipt logic
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Share feature coming soon'),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                        icon: const Icon(Icons.share_outlined, size: 20),
                        label: const Text('Share receipt'),
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFF1A73E8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: MediaQuery.of(context).padding.bottom),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            color: Color(0xFF5F6368),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: valueColor ?? const Color(0xFF3C4043),
          ),
        ),
      ],
    );
  }

  String _formatDateTime(DateTime dateTime) {
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    final month = months[dateTime.month - 1];
    final day = dateTime.day;
    final hour = dateTime.hour > 12 ? dateTime.hour - 12 : dateTime.hour;
    final minute = dateTime.minute.toString().padLeft(2, '0');
    final period = dateTime.hour >= 12 ? 'PM' : 'AM';

    return '$day $month, $hour:$minute $period';
  }
}

// Custom painter for animated checkmark
class CheckMarkPainter extends CustomPainter {
  final double progress;
  final Color color;

  CheckMarkPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final path = Path();

    // Starting point
    final startX = size.width * 0.2;
    final startY = size.height * 0.5;

    // Middle point
    final middleX = size.width * 0.4;
    final middleY = size.height * 0.7;

    // End point
    final endX = size.width * 0.8;
    final endY = size.height * 0.25;

    path.moveTo(startX, startY);

    if (progress < 0.5) {
      // First half: draw to middle point
      final currentProgress = progress * 2;
      final currentX = startX + (middleX - startX) * currentProgress;
      final currentY = startY + (middleY - startY) * currentProgress;
      path.lineTo(currentX, currentY);
    } else {
      // Second half: complete the check
      path.lineTo(middleX, middleY);
      final currentProgress = (progress - 0.5) * 2;
      final currentX = middleX + (endX - middleX) * currentProgress;
      final currentY = middleY + (endY - middleY) * currentProgress;
      path.lineTo(currentX, currentY);
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(CheckMarkPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

// Custom painter for confetti animation
class ConfettiPainter extends CustomPainter {
  final double progress;
  final List<ConfettiParticle> particles;

  ConfettiPainter(this.progress)
      : particles = List.generate(
          30,
          (i) => ConfettiParticle(i),
        );

  @override
  void paint(Canvas canvas, Size size) {
    for (var particle in particles) {
      particle.paint(canvas, size, progress);
    }
  }

  @override
  bool shouldRepaint(ConfettiPainter oldDelegate) => true;
}

class ConfettiParticle {
  final int seed;
  late final double startX;
  late final double endX;
  late final double rotation;
  late final Color color;

  ConfettiParticle(this.seed) {
    final random = math.Random(seed);
    startX = random.nextDouble();
    endX = startX + (random.nextDouble() - 0.5) * 0.3;
    rotation = random.nextDouble() * math.pi * 4;

    final colors = [
      const Color(0xFF1A73E8),
      const Color(0xFF0F9D58),
      const Color(0xFFF4B400),
      const Color(0xFFDB4437),
      const Color(0xFF7B1FA2),
      const Color(0xFFE91E63),
    ];
    color = colors[random.nextInt(colors.length)];
  }

  void paint(Canvas canvas, Size size, double progress) {
    final paint = Paint()..color = color.withOpacity(1 - progress);

    final x = size.width * (startX + (endX - startX) * progress);
    final y = size.height * 0.3 * progress;

    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(rotation * progress);

    // Draw confetti piece (small rectangle)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-3, -6, 6, 12),
        const Radius.circular(2),
      ),
      paint,
    );

    canvas.restore();
  }
}
