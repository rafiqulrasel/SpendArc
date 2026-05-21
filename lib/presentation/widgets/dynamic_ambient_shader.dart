import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';

class DynamicAmbientShader extends StatefulWidget {
  final Widget child;
  const DynamicAmbientShader({super.key, required this.child});

  @override
  State<DynamicAmbientShader> createState() => _DynamicAmbientShaderState();
}

class _DynamicAmbientShaderState extends State<DynamicAmbientShader>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 15),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Stack(
          children: [
            // Underlying dynamic fluid painter
            Positioned.fill(
              child: CustomPaint(
                painter: _FluidAmbientPainter(_controller.value),
              ),
            ),
            // Glassmorphic frosting blur filter overlay
            Positioned.fill(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 70, sigmaY: 70),
                child: Container(
                  color: Colors.black.withOpacity(0.4),
                ),
              ),
            ),
            child!,
          ],
        );
      },
      child: widget.child,
    );
  }
}

class _FluidAmbientPainter extends CustomPainter {
  final double animationVal;
  _FluidAmbientPainter(this.animationVal);

  @override
  void paint(Canvas canvas, Size size) {
    final paint1 = Paint()
      ..color = const Color(0xFF3B82F6).withOpacity(0.35) 
      ..style = PaintingStyle.fill;

    final paint2 = Paint()
      ..color = const Color(0xFF8B5CF6).withOpacity(0.3) 
      ..style = PaintingStyle.fill;

    final paint3 = Paint()
      ..color = const Color(0xFFEC4899).withOpacity(0.25) 
      ..style = PaintingStyle.fill;

    final angle = animationVal * 2 * math.pi;

    final centerX = size.width / 2;
    final centerY = size.height / 2;
    final radius = math.min(size.width, size.height) * 0.4;

    final orb1X = centerX + radius * 0.6 * math.cos(angle);
    final orb1Y = centerY + radius * 0.4 * math.sin(angle);
    canvas.drawCircle(Offset(orb1X, orb1Y), radius * 0.8, paint1);

    final orb2X = centerX + radius * 0.5 * math.cos(angle + math.pi * 2 / 3);
    final orb2Y = centerY + radius * 0.6 * math.sin(angle + math.pi * 2 / 3);
    canvas.drawCircle(Offset(orb2X, orb2Y), radius * 0.9, paint2);

    final orb3X = centerX + radius * 0.7 * math.cos(angle + math.pi * 4 / 3);
    final orb3Y = centerY + radius * 0.5 * math.sin(angle + math.pi * 4 / 3);
    canvas.drawCircle(Offset(orb3X, orb3Y), radius * 0.75, paint3);
  }

  @override
  bool shouldRepaint(covariant _FluidAmbientPainter oldDelegate) {
    return oldDelegate.animationVal != animationVal;
  }
}
