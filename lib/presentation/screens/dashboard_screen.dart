import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../injection.dart';
import '../blocs/transaction_bloc.dart';
import '../blocs/transaction_event.dart';
import '../blocs/transaction_state.dart';
import '../widgets/arc_meter_painter.dart';
import '../widgets/line_chart_painter.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<TransactionBloc>(
      create: (context) => getIt<TransactionBloc>()..add(LoadTransactions()),
      child: Scaffold(
        backgroundColor: const Color(0xFF0F172A),
        appBar: AppBar(
          title: const Text('SpendArc Analytics'),
          backgroundColor: Colors.transparent,
          elevation: 0,
        ),
        body: Builder(
          builder: (bodyContext) {
            return BlocConsumer<TransactionBloc, TransactionState>(
              listener: (context, state) {
                if (state is TransactionLoaded && state.rollbackMessage != null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(state.rollbackMessage!),
                      backgroundColor: Colors.redAccent,
                    ),
                  );
                }
              },
              builder: (context, state) {
                if (state is TransactionLoading || state is TransactionInitial) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (state is TransactionLoaded) {
                  final list = state.transactions.where((t) => t.category.isNotEmpty && t.amount > 0).toList();
                  double spent = list
                      .where((t) => t.isExpense)
                      .fold(0, (sum, t) => sum + t.amount);
                  double percent = (spent / 2000).clamp(0.0, 1.0);

                  return Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        Container(
                          height: 120,
                          padding: EdgeInsets.only(bottom: 10),
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E293B),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: CustomPaint(
                            painter: ArcMeterPainter(percentage: percent),
                            child: Center(
                              child: Text(
                                '\$$spent / \$2000',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          height: 120,
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E293B),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: CustomPaint(
                            painter: LineChartPainter(transactions: list),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Expanded(
                          child: ListView.builder(
                            itemCount: list.length,
                            itemBuilder: (context, index) {
                              final item = list[index];
                              return Dismissible(
                                key: Key(item.id),
                                onDismissed: (_) => context
                                    .read<TransactionBloc>()
                                    .add(DeleteTransactionOptimistic(item.id)),
                                background: Container(color: Colors.redAccent),
                                child: Card(
                                  color: const Color(0xFF1E293B),
                                  child: ListTile(
                                    title: Text(item.category),
                                    trailing: Text(
                                      '\$${item.amount}',
                                      style: TextStyle(
                                        color: item.isExpense
                                            ? Colors.red
                                            : Colors.green,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        )
                      ],
                    ),
                  );
                }
                return const Center(child: Text('Error rendering data'));
              },
            );
          },
        ),
        floatingActionButton: Builder(
          builder: (fabContext) {
            return FloatingActionButton(
              backgroundColor: const Color(0xFF3B82F6),
              onPressed: () => _showAddTransactionSheet(
                context,
                fabContext.read<TransactionBloc>(),
              ),
              child: const Icon(Icons.add, color: Colors.white),
            );
          },
        ),
      ),
    );
  }

  void _showAddTransactionSheet(BuildContext context, TransactionBloc bloc) {
    final amountController = TextEditingController();
    final categoryController = TextEditingController();
    bool isExpense = true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1E293B),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                top: 24,
                left: 24,
                right: 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Add Record',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: categoryController,
                    decoration: const InputDecoration(labelText: 'Category'),
                  ),
                  TextField(
                    controller: amountController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Amount (\$)'),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      FilterChip(
                        label: const Text('Expense'),
                        selected: isExpense,
                        onSelected: (_) => setSheetState(() => isExpense = true),
                      ),
                      FilterChip(
                        label: const Text('Income'),
                        selected: !isExpense,
                        onSelected: (_) =>
                            setSheetState(() => isExpense = false),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () {
                      final amount =
                          double.tryParse(amountController.text) ?? 0.0;
                      final category = categoryController.text;
                      if (amount > 0 && category.isNotEmpty) {
                        bloc.add(
                          AddTransactionLocal(
                            amount: amount,
                            category: category,
                            isExpense: isExpense,
                          ),
                        );
                        Navigator.pop(sheetContext);
                      }
                    },
                    child: const Text('Save'),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            );
          },
        );
      },
    );
  }
}