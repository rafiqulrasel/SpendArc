import 'dart:math';
import 'package:flutter/material.dart';

class ArcMeterPainter extends CustomPainter {
  final double percentage;
  ArcMeterPainter({required this.percentage});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height);
    final radius = min(size.width / 2, size.height) - 10;

    final basePaint = Paint()
      ..color = Colors.white.withOpacity(0.06)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;

    final progressPaint = Paint()
      ..color = percentage > 0.85 ? Colors.redAccent : const Color(0xFF10B981)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 16
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(Rect.fromCircle(center: center, radius: radius), pi, pi, false, basePaint);
    canvas.drawArc(Rect.fromCircle(center: center, radius: radius), pi, pi * percentage, false, progressPaint);
  }

  @override
  bool shouldRepaint(covariant ArcMeterPainter oldDelegate) => oldDelegate.percentage != percentage;
}