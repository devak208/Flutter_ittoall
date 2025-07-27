import 'package:flutter/material.dart';
import 'dart:math' as math;

class SuccessAnimation extends StatefulWidget {
  final String title;
  final String subtitle;
  final VoidCallback? onComplete;
  final Duration duration;

  const SuccessAnimation({
    super.key,
    this.title = 'Bill Saved!',
    this.subtitle = 'Your order has been processed successfully',
    this.onComplete,
    this.duration = const Duration(seconds: 3),
  });

  @override
  State<SuccessAnimation> createState() => _SuccessAnimationState();
}

class _SuccessAnimationState extends State<SuccessAnimation>
    with TickerProviderStateMixin {
  late AnimationController _backgroundController;
  late AnimationController _circleController;
  late AnimationController _checkController;
  late AnimationController _textController;
  late AnimationController _pulseController;

  late Animation<double> _backgroundAnimation;
  late Animation<double> _circleAnimation;
  late Animation<double> _checkAnimation;
  late Animation<double> _textAnimation;
  late Animation<double> _pulseAnimation;

  // App theme colors - matching home screen
  static const Color primaryColor = Color(0xFF2D3748);
  static const Color accentColor = Color(0xFF4A5568);
  static const Color backgroundColor = Color(0xFFF7FAFC);
  static const Color cardColor = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF2D3748);
  static const Color textSecondary = Color(0xFF718096);
  static const Color borderColor = Color(0xFFE2E8F0);
  static const Color successColor = Color(0xFF48BB78);
  static const Color errorColor = Color(0xFFE53E3E);

  @override
  void initState() {
    super.initState();

    // Initialize controllers
    _backgroundController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    
    _circleController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    
    _checkController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    
    _textController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    // Initialize animations
    _backgroundAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _backgroundController,
      curve: Curves.easeOutCubic,
    ));
    
    _circleAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _circleController,
      curve: Curves.elasticOut,
    ));

    _checkAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _checkController,
      curve: Curves.easeOutBack,
    ));

    _textAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _textController,
      curve: Curves.easeOut,
    ));

    _pulseAnimation = Tween<double>(
      begin: 1.0,
      end: 1.1,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));

    // Start animations sequence
    _startAnimationSequence();
  }

  void _startAnimationSequence() async {
    // Background fade in
    await _backgroundController.forward();
    await Future.delayed(const Duration(milliseconds: 100));
    
    // Circle animation
    await _circleController.forward();
    await Future.delayed(const Duration(milliseconds: 200));
    
    // Check animation
    await _checkController.forward();
    await Future.delayed(const Duration(milliseconds: 100));
    
    // Text animation
    await _textController.forward();
    
    // Start pulse animation for subtle effect
    _pulseController.repeat(reverse: true);
    
    // Wait for the specified duration then call onComplete
    await Future.delayed(widget.duration - const Duration(milliseconds: 1500));
    
    if (widget.onComplete != null) {
      widget.onComplete!();
    }
  }

  @override
  void dispose() {
    _backgroundController.dispose();
    _circleController.dispose();
    _checkController.dispose();
    _textController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AnimatedBuilder(
        animation: _backgroundAnimation,
        builder: (context, child) {
          return Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  backgroundColor.withOpacity(_backgroundAnimation.value * 0.98),
                  backgroundColor.withOpacity(_backgroundAnimation.value * 0.95),
                ],
              ),
            ),
            child: SafeArea(
              child: Center(
                child: AnimatedBuilder(
                  animation: Listenable.merge([
                    _circleController,
                    _checkController,
                    _textController,
                    _pulseController,
                  ]),
                  builder: (context, child) {
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Success Icon with Animation
                        Transform.scale(
                          scale: _pulseAnimation.value,
                          child: Container(
                            width: 160,
                            height: 160,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                // Outermost pulse ring
                                AnimatedBuilder(
                                  animation: _pulseController,
                                  builder: (context, child) {
                                    return Transform.scale(
                                      scale: 1.0 + (_pulseController.value * 0.2),
                                      child: Container(
                                        width: 160,
                                        height: 160,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: successColor.withOpacity(
                                              0.2 * (1 - _pulseController.value)
                                            ),
                                            width: 2,
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                                // Middle ring
                                AnimatedBuilder(
                                  animation: _circleAnimation,
                                  builder: (context, child) {
                                    return Transform.scale(
                                      scale: _circleAnimation.value,
                                      child: Container(
                                        width: 140,
                                        height: 140,
                                        decoration: BoxDecoration(
                                          color: successColor.withOpacity(0.08),
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: successColor.withOpacity(0.25),
                                            width: 2,
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                                // Inner success circle
                                AnimatedBuilder(
                                  animation: _circleAnimation,
                                  builder: (context, child) {
                                    return Transform.scale(
                                      scale: _circleAnimation.value,
                                      child: Container(
                                        width: 100,
                                        height: 100,
                                        decoration: BoxDecoration(
                                          color: successColor,
                                          shape: BoxShape.circle,
                                          boxShadow: [
                                            BoxShadow(
                                              color: successColor.withOpacity(0.3),
                                              blurRadius: 20,
                                              offset: const Offset(0, 8),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                                // Check mark
                                AnimatedBuilder(
                                  animation: _checkAnimation,
                                  builder: (context, child) {
                                    return CustomPaint(
                                      size: const Size(50, 50),
                                      painter: CheckMarkPainter(
                                        progress: _checkAnimation.value,
                                        color: cardColor,
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                        
                        const SizedBox(height: 40),
                        
                        // Title with fade in animation
                        AnimatedBuilder(
                          animation: _textAnimation,
                          builder: (context, child) {
                            return Opacity(
                              opacity: _textAnimation.value,
                              child: Transform.translate(
                                offset: Offset(0, (1 - _textAnimation.value) * 30),
                                child: Text(
                                  widget.title,
                                  style: TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w700,
                                    color: textPrimary,
                                    letterSpacing: -0.5,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            );
                          },
                        ),
                        
                        const SizedBox(height: 12),
                        
                        // Subtitle with fade in animation
                        AnimatedBuilder(
                          animation: _textAnimation,
                          builder: (context, child) {
                            return Opacity(
                              opacity: _textAnimation.value * 0.9,
                              child: Transform.translate(
                                offset: Offset(0, (1 - _textAnimation.value) * 20),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 32),
                                  child: Text(
                                    widget.subtitle,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      color: textSecondary,
                                      height: 1.5,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                        
                        const SizedBox(height: 60),
                        
                        // Animated dots indicator
                        AnimatedBuilder(
                          animation: _textAnimation,
                          builder: (context, child) {
                            return Opacity(
                              opacity: _textAnimation.value * 0.6,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: List.generate(3, (index) {
                                  return AnimatedContainer(
                                    duration: Duration(
                                      milliseconds: 300 + (index * 100)
                                    ),
                                    margin: const EdgeInsets.symmetric(horizontal: 4),
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: successColor.withOpacity(
                                        _textAnimation.value * 0.7
                                      ),
                                      shape: BoxShape.circle,
                                    ),
                                  );
                                }),
                              ),
                            );
                          },
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class CheckMarkPainter extends CustomPainter {
  final double progress;
  final Color color;

  CheckMarkPainter({
    required this.progress,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    final path = Path();
    
    // Check mark path
    final startPoint = Offset(size.width * 0.2, size.height * 0.5);
    final middlePoint = Offset(size.width * 0.4, size.height * 0.7);
    final endPoint = Offset(size.width * 0.8, size.height * 0.3);

    path.moveTo(startPoint.dx, startPoint.dy);
    path.lineTo(middlePoint.dx, middlePoint.dy);
    path.lineTo(endPoint.dx, endPoint.dy);

    final pathMetric = path.computeMetrics().first;
    final pathToDraw = pathMetric.extractPath(0, pathMetric.length * progress);

    canvas.drawPath(pathToDraw, paint);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => true;
}

// Function to show the success animation as an overlay
void showSuccessAnimation(
  BuildContext context, {
  String title = 'Bill Saved!',
  String subtitle = 'Your order has been processed successfully',
  VoidCallback? onComplete,
  Duration duration = const Duration(seconds: 3),
}) {
  late OverlayEntry overlayEntry;
  
  overlayEntry = OverlayEntry(
    builder: (context) => SuccessAnimation(
      title: title,
      subtitle: subtitle,
      duration: duration,
      onComplete: () {
        overlayEntry.remove();
        if (onComplete != null) {
          onComplete();
        }
      },
    ),
  );

  Overlay.of(context).insert(overlayEntry);
}
