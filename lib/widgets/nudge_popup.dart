import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/nudge_service.dart';

class NudgePopup extends StatefulWidget {
  final NudgeMessage nudge;
  final VoidCallback? onAction;
  final VoidCallback? onDismiss;

  const NudgePopup({
    super.key,
    required this.nudge,
    this.onAction,
    this.onDismiss,
  });

  @override
  State<NudgePopup> createState() => _NudgePopupState();
}

class _NudgePopupState extends State<NudgePopup>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.elasticOut),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final maxWidth = (media.size.width - 48);
    final dialogWidth = maxWidth > 420 ? 420.0 : maxWidth;
    final dialogHeight = media.size.height * 0.75;

    return Material(
      color: Colors.transparent,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: ScaleTransition(
          scale: _scaleAnimation,
          child: Center(
            child: Container(
              width: dialogWidth,
              constraints: BoxConstraints(maxHeight: dialogHeight),
              margin: const EdgeInsets.all(24),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.15),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Icon with animation
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: widget.nudge.color.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Icon(
                        widget.nudge.icon,
                        size: 36,
                        color: widget.nudge.color,
                      ),
                    ),
                    const SizedBox(height: 20),
                    
                    // Message
                    Text(
                      widget.nudge.message,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.manrope(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF1B1F24),
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 24),
                    
                    // Action buttons
                    Row(
                      children: [
                        if (widget.nudge.actionText != null) ...[
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () {
                                widget.onAction?.call();
                                Navigator.of(context).pop();
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: widget.nudge.color,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Text(
                                widget.nudge.actionText!,
                                style: GoogleFonts.manrope(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          child: TextButton(
                            onPressed: () {
                              widget.onDismiss?.call();
                              Navigator.of(context).pop();
                            },
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: BorderSide(
                                  color: const Color(0xFF1B1F24).withOpacity(0.2),
                                ),
                              ),
                            ),
                            child: Text(
                              'Got it',
                              style: GoogleFonts.manrope(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                                color: const Color(0xFF1B1F24),
                              ),
                            ),
                          ),
                        ),
                      ],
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
}

class NudgeOverlay extends StatefulWidget {
  final Widget child;
  final List<NudgeMessage> nudges;
  final Function(NudgeMessage)? onNudgeAction;
  final Function(NudgeMessage)? onNudgeDismiss;

  const NudgeOverlay({
    super.key,
    required this.child,
    required this.nudges,
    this.onNudgeAction,
    this.onNudgeDismiss,
  });

  @override
  State<NudgeOverlay> createState() => _NudgeOverlayState();
}

class _NudgeOverlayState extends State<NudgeOverlay> {
  final List<NudgeMessage> _pendingNudges = [];
  bool _isShowingNudge = false;

  @override
  void initState() {
    super.initState();
    _pendingNudges.addAll(widget.nudges);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showNextNudge();
    });
  }

  @override
  void didUpdateWidget(NudgeOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.nudges.length != widget.nudges.length) {
      _pendingNudges.clear();
      _pendingNudges.addAll(widget.nudges);
      if (!_isShowingNudge) {
        _showNextNudge();
      }
    }
  }

  void _showNextNudge() {
    if (_pendingNudges.isEmpty || _isShowingNudge) return;
    
    _isShowingNudge = true;
    final nudge = _pendingNudges.removeAt(0);
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => NudgePopup(
        nudge: nudge,
        onAction: () => widget.onNudgeAction?.call(nudge),
        onDismiss: () => widget.onNudgeDismiss?.call(nudge),
      ),
    ).then((_) {
      _isShowingNudge = false;
      // Show next nudge after a short delay
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) _showNextNudge();
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
      ],
    );
  }
}

// Floating nudge notification (less intrusive)
class FloatingNudge extends StatefulWidget {
  final NudgeMessage nudge;
  final VoidCallback? onTap;
  final VoidCallback? onDismiss;

  const FloatingNudge({
    super.key,
    required this.nudge,
    this.onTap,
    this.onDismiss,
  });

  @override
  State<FloatingNudge> createState() => _FloatingNudgeState();
}

class _FloatingNudgeState extends State<FloatingNudge>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.elasticOut));
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
    _controller.forward();

    // Auto dismiss after 5 seconds
    Future.delayed(const Duration(seconds: 5), () {
      if (mounted) _dismiss();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _dismiss() {
    _controller.reverse().then((_) {
      widget.onDismiss?.call();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: MediaQuery.of(context).padding.top + 16,
      left: 16,
      right: 16,
      child: SlideTransition(
        position: _slideAnimation,
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Material(
            color: Colors.transparent,
            child: GestureDetector(
              onTap: widget.onTap,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: widget.nudge.color.withOpacity(0.95),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: widget.nudge.color.withOpacity(0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Icon(
                      widget.nudge.icon,
                      color: Colors.white,
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        widget.nudge.message,
                        style: GoogleFonts.manrope(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: _dismiss,
                      child: Icon(
                        Icons.close_rounded,
                        color: Colors.white.withOpacity(0.8),
                        size: 20,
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
}
