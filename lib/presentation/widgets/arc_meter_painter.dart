import 'dart:math';
import 'package:flutter/material.dart';

class AnimatedArcMeter extends StatefulWidget {
  final double percentage;
  final Widget? child;
  const AnimatedArcMeter({super.key, required this.percentage, this.child});

  @override
  State<AnimatedArcMeter> createState() => _AnimatedArcMeterState();
}

class _AnimatedArcMeterState extends State<AnimatedArcMeter> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _animation = Tween<double>(begin: 0.0, end: widget.percentage).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );
    _controller.forward();
  }

  @override
  void didUpdateWidget(covariant AnimatedArcMeter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.percentage != widget.percentage) {
      _animation = Tween<double>(
        begin: _animation.value,
        end: widget.percentage,
      ).animate(
        CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
      );
      _controller.reset();
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return CustomPaint(
          painter: ArcMeterPainter(percentage: _animation.value),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

class ArcMeterPainter extends CustomPainter {
  final double percentage;
  ArcMeterPainter({required this.percentage});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height);
    final radius = min(size.width / 2, size.height) - 16;

    final basePaint = Paint()
      ..color = Colors.white.withOpacity(0.05)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;

    final progressPaint = Paint()
      ..color = percentage >= 1.0 ? Colors.redAccent : const Color(0xFF10B981)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 16
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(Rect.fromCircle(center: center, radius: radius), pi, pi, false, basePaint);
    canvas.drawArc(Rect.fromCircle(center: center, radius: radius), pi, pi * percentage, false, progressPaint);
  }

  @override
  bool shouldRepaint(covariant ArcMeterPainter oldDelegate) => oldDelegate.percentage != percentage;
}