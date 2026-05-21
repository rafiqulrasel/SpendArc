import 'package:flutter/material.dart';
import '../../domain/entities/transaction_entity.dart';

class LineChartPainter extends CustomPainter {
  final List<TransactionEntity> transactions;
  LineChartPainter({required this.transactions});

  @override
  void paint(Canvas canvas, Size size) {
    final expenses = transactions.where((t) => t.isExpense && t.amount > 0).toList();
    if (expenses.length < 2) {
      final textPainter = TextPainter(
        text: TextSpan(
          text: 'Add at least 2 expenses to visualize trends',
          style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 13),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      textPainter.paint(
        canvas,
        Offset((size.width - textPainter.width) / 2, (size.height - textPainter.height) / 2),
      );
      return;
    }

    final linePaint = Paint()
      ..color = const Color(0xFF3B82F6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;

    final double stepX = size.width / (expenses.length - 1);
    final maxAmount = expenses.map((t) => t.amount).reduce((a, b) => a > b ? a : b);

    final List<Offset> points = [];
    for (int i = 0; i < expenses.length; i++) {
      double x = i * stepX;
      double y = size.height - (expenses[i].amount / (maxAmount == 0 ? 1 : maxAmount) * (size.height - 24));
      points.add(Offset(x, y));
    }

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }
    canvas.drawPath(path, linePaint);

    for (var point in points) {
      canvas.drawCircle(point, 4, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant LineChartPainter oldDelegate) => oldDelegate.transactions != transactions;
}