import 'package:flutter/material.dart';
import '../../domain/entities/transaction_entity.dart';

class AnimatedLineChart extends StatefulWidget {
  final List<TransactionEntity> transactions;
  const AnimatedLineChart({super.key, required this.transactions});

  @override
  State<AnimatedLineChart> createState() => _AnimatedLineChartState();
}

class _AnimatedLineChartState extends State<AnimatedLineChart> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _animation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );
    _controller.forward();
  }

  @override
  void didUpdateWidget(covariant AnimatedLineChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.transactions.length != widget.transactions.length) {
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
          painter: LineChartPainter(
            transactions: widget.transactions,
            drawProgress: _animation.value,
          ),
        );
      },
    );
  }
}

class LineChartPainter extends CustomPainter {
  final List<TransactionEntity> transactions;
  final double drawProgress;
  LineChartPainter({required this.transactions, this.drawProgress = 1.0});

  @override
  void paint(Canvas canvas, Size size) {
    final expenses = transactions.where((t) => t.isExpense && t.amount > 0).toList();
    final incomes = transactions.where((t) => !t.isExpense && t.amount > 0).toList();

    if (expenses.isEmpty && incomes.isEmpty) {
      final textPainter = TextPainter(
        text: TextSpan(
          text: 'Add records to visualize cash-flow trends',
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

    const double leftGutter = 35.0;
    
    // Find absolute maximum amount across both trends for dynamic scaled Y-axis
    final allAmounts = [...expenses.map((t) => t.amount), ...incomes.map((t) => t.amount)];
    final maxAmount = allAmounts.isNotEmpty ? allAmounts.reduce((a, b) => a > b ? a : b) : 0.0;

    // Draw background Grid lines & Left Axis Ruler Numbers:
    final gridPaint = Paint()
      ..color = Colors.white.withOpacity(0.04)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    for (int i = 0; i <= 4; i++) {
      final y = size.height * (i / 4);
      canvas.drawLine(Offset(leftGutter, y), Offset(size.width, y), gridPaint);

      // Y-axis dollar value calculation (scale goes from bottom=0 to top=maxAmount):
      final gridVal = maxAmount * (1.0 - (i / 4.0));
      final textPainter = TextPainter(
        text: TextSpan(
          text: '\$${gridVal.toInt()}',
          style: TextStyle(
            color: Colors.white.withOpacity(0.35),
            fontSize: 8.5,
            fontWeight: FontWeight.w500,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      textPainter.paint(
        canvas,
        Offset(leftGutter - textPainter.width - 6, y - textPainter.height / 2),
      );
    }

    // Plot Income Trend (Green) first:
    _drawCurve(canvas, size, incomes, maxAmount, const Color(0xFF10B981), leftGutter, drawProgress);

    // Plot Expense Trend (Red) next:
    _drawCurve(canvas, size, expenses, maxAmount, const Color(0xFFEF4444), leftGutter, drawProgress);
  }

  void _drawCurve(Canvas canvas, Size size, List<TransactionEntity> data, double maxAmount, Color color, double leftGutter, double drawProgress) {
    if (data.length < 2) {
      if (data.isNotEmpty && drawProgress > 0.15) {
        final double targetY = size.height - (data.first.amount / (maxAmount == 0 ? 1 : maxAmount) * (size.height - 54)) - 14;
        final double y = size.height - (size.height - targetY) * drawProgress;
        final point = Offset(leftGutter + (size.width - leftGutter - 8) / 2, y);

        final circlePaint = Paint()..color = Colors.white;
        final borderPaint = Paint()
          ..color = color
          ..strokeWidth = 2.0
          ..style = PaintingStyle.stroke;
        final pulsePaint = Paint()
          ..color = color.withOpacity(0.15)
          ..style = PaintingStyle.fill;

        canvas.drawCircle(point, 8.0, pulsePaint);
        canvas.drawCircle(point, 4.0, circlePaint);
        canvas.drawCircle(point, 4.0, borderPaint);
        _drawLabel(canvas, point, data.first, color, leftGutter, size.width);
      }
      return;
    }

    final double stepX = (size.width - leftGutter - 8) / (data.length - 1);
    final List<Offset> points = [];
    for (int i = 0; i < data.length; i++) {
      double x = leftGutter + i * stepX;
      double targetY = size.height - (data[i].amount / (maxAmount == 0 ? 1 : maxAmount) * (size.height - 54)) - 14;
      // Morph and spring upwards dynamically!
      double y = size.height - (size.height - targetY) * drawProgress;
      points.add(Offset(x, y));
    }

    // Generate Bezier path:
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 0; i < points.length - 1; i++) {
      final p0 = points[i];
      final p1 = points[i + 1];
      final controlPoint1 = Offset(p0.dx + (p1.dx - p0.dx) / 2, p0.dy);
      final controlPoint2 = Offset(p0.dx + (p1.dx - p0.dx) / 2, p1.dy);
      path.cubicTo(
        controlPoint1.dx, controlPoint1.dy,
        controlPoint2.dx, controlPoint2.dy,
        p1.dx, p1.dy,
      );
    }

    // Area fill gradient below curve:
    final fillPath = Path.from(path)
      ..lineTo(points.last.dx, size.height)
      ..lineTo(points.first.dx, size.height)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          color.withOpacity(0.12),
          color.withOpacity(0.0),
        ],
      ).createShader(Rect.fromLTRB(leftGutter, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    canvas.drawPath(fillPath, fillPaint);

    // Neon glow underneath path
    final glowPaint = Paint()
      ..color = color.withOpacity(0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7.0
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, glowPaint);

    final linePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, linePaint);

    // Draw node circles and dynamic labels:
    final circlePaint = Paint()..color = Colors.white;
    final borderPaint = Paint()
      ..color = color
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;
    final pulsePaint = Paint()
      ..color = color.withOpacity(0.15)
      ..style = PaintingStyle.fill;

    for (int i = 0; i < data.length; i++) {
      final point = points[i];
      // Only render nodes and tooltips when they've risen off the bottom to avoid clutter on start
      if (drawProgress > 0.15) {
        canvas.drawCircle(point, 8.0, pulsePaint); // Pulsating aura
        canvas.drawCircle(point, 4, circlePaint);
        canvas.drawCircle(point, 4, borderPaint);
        _drawLabel(canvas, point, data[i], color, leftGutter, size.width);
      }
    }
  }

  void _drawLabel(Canvas canvas, Offset point, TransactionEntity item, Color color, double leftGutter, double canvasWidth) {
    final textPainter = TextPainter(
      text: TextSpan(
        text: '\$${item.amount.toInt()}\n${item.category}',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 9.0,
          fontWeight: FontWeight.bold,
          height: 1.1,
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout();

    const double horizontalPadding = 5.0;
    const double verticalPadding = 3.0;
    final double labelYOffset = textPainter.height + 12;

    // Dynamic clamping to prevent boundary clipping:
    double labelX = point.dx;
    final double halfWidth = textPainter.width / 2 + horizontalPadding;
    if (labelX - halfWidth < leftGutter) {
      labelX = leftGutter + halfWidth;
    }
    if (labelX + halfWidth > canvasWidth) {
      labelX = canvasWidth - halfWidth;
    }

    final double rectLeft = labelX - textPainter.width / 2 - horizontalPadding;
    final double rectTop = point.dy - labelYOffset - verticalPadding;
    final double rectRight = labelX + textPainter.width / 2 + horizontalPadding;
    final double rectBottom = point.dy - 12 + verticalPadding;

    final RRect backgroundRRect = RRect.fromRectAndRadius(
      Rect.fromLTRB(rectLeft, rectTop, rectRight, rectBottom),
      const Radius.circular(4.0),
    );

    final bgPaint = Paint()
      ..color = const Color(0xFF0F172A).withOpacity(0.85)
      ..style = PaintingStyle.fill;

    final labelBorderPaint = Paint()
      ..color = color.withOpacity(0.5)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    canvas.drawRRect(backgroundRRect, bgPaint);
    canvas.drawRRect(backgroundRRect, labelBorderPaint);

    textPainter.paint(
      canvas,
      Offset(labelX - textPainter.width / 2, point.dy - labelYOffset),
    );
  }

  @override
  bool shouldRepaint(covariant LineChartPainter oldDelegate) {
    return oldDelegate.transactions != transactions || oldDelegate.drawProgress != drawProgress;
  }
}