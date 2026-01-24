import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ChallengeAlert extends StatefulWidget {
  const ChallengeAlert({super.key});

  @override
  State<ChallengeAlert> createState() => _ChallengeAlertState();
}

class _ChallengeAlertState extends State<ChallengeAlert>
    with TickerProviderStateMixin {
  late final String currentUserId;
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    currentUserId = FirebaseAuth.instance.currentUser!.uid;

    _animationController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeOutBack,
      ),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeIn,
      ),
    );

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Color _getChallengeColor(int index) {
    final colors = [
      const Color(0xFF1A73E8), // Blue
      const Color(0xFF0F9D58), // Green
      const Color(0xFFF4B400), // Yellow/Gold
      const Color(0xFFDB4437), // Red
      const Color(0xFF7B1FA2), // Purple
    ];
    return colors[index % colors.length];
  }

  IconData _getChallengeIcon(String title) {
    final lowerTitle = title.toLowerCase();
    if (lowerTitle.contains('save') || lowerTitle.contains('budget')) {
      return Icons.savings_outlined;
    } else if (lowerTitle.contains('payment') ||
        lowerTitle.contains('transaction')) {
      return Icons.payments_outlined;
    } else if (lowerTitle.contains('week') || lowerTitle.contains('month')) {
      return Icons.calendar_today_outlined;
    }
    return Icons.emoji_events_outlined;
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(20),
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('challenges')
                .where('userId', isEqualTo: currentUserId)
                .snapshots(),
            builder: (context, snapshot) {
              /// LOADING
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Container(
                  height: 200,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: const Center(
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor:
                          AlwaysStoppedAnimation<Color>(Color(0xFF1A73E8)),
                    ),
                  ),
                );
              }

              if (!snapshot.hasData) {
                return const SizedBox.shrink();
              }

              /// ---------------- LOCAL FILTER ----------------
              final allDocs = snapshot.data!.docs;

              final activeChallenges = allDocs
                  .map((e) => e.data() as Map<String, dynamic>)
                  .where((c) => c['status'] == 'active')
                  .toList();

              /// ---------------- LOCAL SORT ----------------
              activeChallenges.sort((a, b) {
                final aTime = (a['createdAt'] as Timestamp).toDate();
                final bTime = (b['createdAt'] as Timestamp).toDate();
                return bTime.compareTo(aTime);
              });

              /// PRINT TO CONSOLE
              for (final c in activeChallenges) {
                debugPrint(
                  "Challenge: ${c['title']} | "
                  "Progress: ${c['progress']} / ${c['target']} ${c['unit']}",
                );
              }

              if (activeChallenges.isEmpty) {
                return _buildEmptyState(context);
              }

              /// ---------------- UI ----------------
              return Container(
                constraints: const BoxConstraints(maxHeight: 500),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Header
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(24),
                          topRight: Radius.circular(24),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1A73E8).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.emoji_events,
                              color: Color(0xFF1A73E8),
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text(
                              'Your Challenges',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF3C4043),
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(
                              Icons.close,
                              color: Color(0xFF5F6368),
                            ),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                        ],
                      ),
                    ),

                    // Challenge Cards
                    Flexible(
                      child: Container(
                        color: Colors.white,
                        child: PageView.builder(
                          controller: PageController(viewportFraction: 0.88),
                          itemCount: activeChallenges.length,
                          itemBuilder: (context, index) {
                            final challenge = activeChallenges[index];
                            final num progress = challenge['progress'] ?? 0;
                            final num target = challenge['target'] ?? 0;
                            final double percent = target == 0
                                ? 0
                                : (progress / target).clamp(0.0, 1.0);

                            return _buildChallengeCard(
                              challenge,
                              progress,
                              target,
                              percent,
                              index,
                            );
                          },
                        ),
                      ),
                    ),

                    // Bottom section
                    Container(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.only(
                          bottomLeft: Radius.circular(24),
                          bottomRight: Radius.circular(24),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Swipe to see more',
                            style: TextStyle(
                              fontSize: 13,
                              color: const Color(0xFF5F6368).withOpacity(0.7),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.swipe,
                            size: 16,
                            color: const Color(0xFF5F6368).withOpacity(0.7),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildChallengeCard(
    Map<String, dynamic> challenge,
    num progress,
    num target,
    double percent,
    int index,
  ) {
    final color = _getChallengeColor(index);
    final icon = _getChallengeIcon(challenge['title'] ?? '');

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withOpacity(0.08),
            color.withOpacity(0.03),
          ],
        ),
        border: Border.all(
          color: color.withOpacity(0.2),
          width: 1.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icon and Title
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    icon,
                    color: color,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    challenge['title'] ?? '',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF3C4043),
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Progress stats
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Progress',
                      style: TextStyle(
                        fontSize: 12,
                        color: const Color(0xFF5F6368).withOpacity(0.8),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${progress.toStringAsFixed(0)} ${challenge['unit'] ?? ''}',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: color,
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Target',
                      style: TextStyle(
                        fontSize: 12,
                        color: const Color(0xFF5F6368).withOpacity(0.8),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${target.toStringAsFixed(0)} ${challenge['unit'] ?? ''}',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF3C4043),
                      ),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Progress Bar
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${(percent * 100).toStringAsFixed(0)}% complete',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF5F6368).withOpacity(0.9),
                      ),
                    ),
                    if (percent >= 1.0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F9D58).withOpacity(0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.check_circle,
                              size: 14,
                              color: Color(0xFF0F9D58),
                            ),
                            SizedBox(width: 4),
                            Text(
                              'Done',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF0F9D58),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Stack(
                    children: [
                      Container(
                        height: 10,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8EAED),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      FractionallySizedBox(
                        widthFactor: percent,
                        child: Container(
                          height: 10,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                color,
                                color.withOpacity(0.7),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Motivation message
            if (percent < 1.0)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFFE8EAED),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.lightbulb_outline,
                      size: 18,
                      color: color,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _getMotivationMessage(percent),
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF5F6368),
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFFF8F9FA),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.emoji_events_outlined,
              size: 48,
              color: const Color(0xFF5F6368).withOpacity(0.5),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            "No active challenges",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: Color(0xFF3C4043),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Start a new challenge to track your goals",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: const Color(0xFF5F6368).withOpacity(0.8),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context),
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
                "Got it",
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getMotivationMessage(double percent) {
    if (percent >= 0.8) {
      return "Almost there! Keep going! 🎯";
    } else if (percent >= 0.5) {
      return "You're halfway there! Great progress! 💪";
    } else if (percent >= 0.25) {
      return "Nice start! Keep up the momentum! 🚀";
    } else {
      return "Every step counts! You've got this! ✨";
    }
  }
}
