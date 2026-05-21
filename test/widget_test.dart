import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spend_arc/domain/entities/transaction_entity.dart';
import 'package:spend_arc/presentation/widgets/arc_meter_painter.dart';
import 'package:spend_arc/presentation/widgets/line_chart_painter.dart';

void main() {
  group('Widget Tests (Module 5)', () {
    // Widget Test 1: Dashboard Arc Meter Widget Test
    testWidgets('AnimatedArcMeter should render CustomPaint with easeOutBack dynamic paint', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: AnimatedArcMeter(
                percentage: 0.75,
              ),
            ),
          ),
        ),
      );

      // Verify CustomPaint is present in the tree
      final customPaintFinder = find.byWidgetPredicate(
        (widget) => widget is CustomPaint && widget.painter is ArcMeterPainter,
      );
      expect(customPaintFinder, findsOneWidget);

      // Trigger frame transition to verify smooth animation progression
      await tester.pump(const Duration(milliseconds: 100));
      expect(customPaintFinder, findsOneWidget);
    });

    // Widget Test 2: Bezier Line Chart Widget Test
    testWidgets('AnimatedLineChart should render CustomPaint Bezier lines from transactions list', (WidgetTester tester) async {
      final testList = [
        TransactionEntity(
          id: '1',
          amount: 100.0,
          category: 'Food',
          date: DateTime(2026, 5, 20),
          isExpense: true,
        ),
        TransactionEntity(
          id: '2',
          amount: 150.0,
          category: 'Shopping',
          date: DateTime(2026, 5, 21),
          isExpense: true,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 300,
                height: 200,
                child: AnimatedLineChart(
                  transactions: testList,
                ),
              ),
            ),
          ),
        ),
      );


      final customPaintFinder = find.byWidgetPredicate(
        (widget) => widget is CustomPaint && widget.painter is LineChartPainter,
      );
      expect(customPaintFinder, findsOneWidget);

      // Let animation finish completely
      await tester.pumpAndSettle();
      expect(customPaintFinder, findsOneWidget);
    });
  });
}
