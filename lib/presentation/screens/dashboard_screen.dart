import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../injection.dart';
import '../blocs/transaction_bloc.dart';
import '../blocs/transaction_event.dart';
import '../blocs/transaction_state.dart';
import '../blocs/sync_bloc.dart';
import '../blocs/sync_state.dart';
import '../widgets/arc_meter_painter.dart';
import '../widgets/line_chart_painter.dart';
import '../widgets/spring_swipe_dismissible.dart';
import '../widgets/particle_burst_engine.dart';
import '../widgets/responsive_layout.dart';
import '../widgets/dynamic_ambient_shader.dart';
import '../../domain/entities/transaction_entity.dart';

class DashboardScreen extends StatelessWidget {
  final String? selectedTransactionId;
  const DashboardScreen({super.key, this.selectedTransactionId});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<TransactionBloc>(
          create: (context) => getIt<TransactionBloc>()..add(LoadTransactions()),
        ),
        BlocProvider<SyncBloc>(
          create: (context) => getIt<SyncBloc>(),
        ),
      ],
      child: DynamicAmbientShader(
        child: ParticleBurstOverlay(
          child: Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              title: const Text('SpendArc Analytics'),
              backgroundColor: Colors.transparent,
              elevation: 0,
              actions: [
                BlocBuilder<SyncBloc, SyncState>(
                  builder: (context, state) {
                    if (state is SyncInProgress) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16.0),
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF3B82F6)),
                          ),
                        ),
                      );
                    }
                    if (state is SyncFailure) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16.0),
                        child: Icon(Icons.cloud_off, color: Colors.redAccent, size: 20),
                      );
                    }
                    return const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16.0),
                      child: Icon(Icons.cloud_done, color: Color(0xFF10B981), size: 20),
                    );
                  },
                ),
              ],
            ),
            body: Builder(
              builder: (bodyContext) {
                return BlocConsumer<TransactionBloc, TransactionState>(
                  listener: (context, state) {
                    if (state is TransactionLoaded) {
                      if (state.rollbackMessage != null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(state.rollbackMessage!),
                            backgroundColor: Colors.redAccent,
                          ),
                        );
                      }
                      if (selectedTransactionId != null) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          _showTransactionDetailsDialog(context, selectedTransactionId!);
                        });
                      }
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
                      double dynamicIncome = list
                          .where((t) => !t.isExpense)
                          .fold(0, (sum, t) => sum + t.amount);
                      double budgetLimit = dynamicIncome;
                      double percent = budgetLimit > 0 ? (spent / budgetLimit).clamp(0.0, 1.0) : (spent > 0 ? 1.0 : 0.0);

                      return Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: ResponsiveLayout(
                          mobile: _buildMobileLayout(list, spent, budgetLimit, percent),
                          tablet: _buildTabletLayout(list, spent, budgetLimit, percent),
                          desktop: _buildDesktopLayout(context, list, spent, budgetLimit, percent),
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
        ),
      ),
    );
  }

  Widget _buildMobileLayout(List<TransactionEntity> list, double spent, double budgetLimit, double percent) {
    return Column(
      children: [
        _buildArcMeterCard(spent, budgetLimit, percent),
        const SizedBox(height: 16),
        _buildChartCard(list),
        const SizedBox(height: 16),
        Expanded(child: _buildTransactionList(list)),
      ],
    );
  }

  Widget _buildTabletLayout(List<TransactionEntity> list, double spent, double budgetLimit, double percent) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 5,
          child: Column(
            children: [
              _buildArcMeterCard(spent, budgetLimit, percent),
              const SizedBox(height: 16),
              _buildChartCard(list),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          flex: 5,
          child: _buildTransactionList(list),
        ),
      ],
    );
  }

  Widget _buildDesktopLayout(BuildContext context, List<TransactionEntity> list, double spent, double budgetLimit, double percent) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSidebar(),
        const SizedBox(width: 24),
        Expanded(
          flex: 6,
          child: Column(
            children: [
              _buildArcMeterCard(spent, budgetLimit, percent),
              const SizedBox(height: 24),
              _buildChartCard(list),
            ],
          ),
        ),
        const SizedBox(width: 24),
        Expanded(
          flex: 4,
          child: _buildTransactionList(list),
        ),
        const SizedBox(width: 24),
      ],
    );
  }

  Widget _buildSidebar() {
    return Container(
      width: 240,
      height: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B).withOpacity(0.5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF334155).withOpacity(0.5), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.all(24.0),
            child: Row(
              children: [
                Icon(Icons.account_balance_wallet, color: Color(0xFF3B82F6), size: 28),
                SizedBox(width: 12),
                Text(
                  'SpendArc',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _buildSidebarItem(Icons.dashboard, 'Dashboard', isActive: true),
          _buildSidebarItem(Icons.receipt_long, 'Transactions'),
          _buildSidebarItem(Icons.analytics, 'Analytics'),
          _buildSidebarItem(Icons.settings, 'Settings'),
        ],
      ),
    );
  }

  Widget _buildSidebarItem(IconData icon, String title, {bool isActive = false}) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: isActive ? const Color(0xFF3B82F6).withOpacity(0.15) : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: ListTile(
        leading: Icon(icon, color: isActive ? const Color(0xFF3B82F6) : const Color(0xFF94A3B8)),
        title: Text(
          title,
          style: TextStyle(
            color: isActive ? Colors.white : const Color(0xFF94A3B8),
            fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        dense: true,
      ),
    );
  }

  Widget _buildArcMeterCard(double spent, double budgetLimit, double percent) {
    final bool hasNoIncome = budgetLimit == 0.0;
    return Container(
      height: 180,
      padding: const EdgeInsets.only(bottom: 12),
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B).withOpacity(0.7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF334155).withOpacity(0.3)),
      ),
      child: AnimatedArcMeter(
        percentage: percent,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 24.0),
            child: Text(
              '\$$spent / \$$budgetLimit',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: hasNoIncome ? Colors.redAccent : Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChartCard(List<TransactionEntity> list) {
    return Container(
      height: 180,
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B).withOpacity(0.7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF334155).withOpacity(0.3)),
      ),
      child: AnimatedLineChart(transactions: list),
    );
  }

  Widget _buildTransactionList(List<TransactionEntity> list) {
    return Scrollbar(
      thumbVisibility: true,
      interactive: true,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: list.length,
        itemBuilder: (context, index) {
          final item = list[index];
          final isPending = item.isPending;
          return Builder(
            builder: (cardContext) {
              return SpringSwipeDismissible(
                key: Key(item.id),
                onDismissed: () {
                  final box = cardContext.findRenderObject() as RenderBox?;
                  if (box != null) {
                    final position = box.localToGlobal(Offset(box.size.width * 0.7, box.size.height / 2));
                    ParticleBurstOverlay.spawn(context, position, isExpense: item.isExpense);
                  }
                  context.read<TransactionBloc>().add(DeleteTransactionOptimistic(item.id));
                },
                child: Opacity(
                  opacity: isPending ? 0.6 : 1.0,
                  child: Card(
                    color: const Color(0xFF1E293B).withOpacity(0.8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: BorderSide(color: const Color(0xFF334155).withOpacity(0.3)),
                    ),
                    child: ListTile(
                      title: Row(
                        children: [
                          Text(item.category),
                          if (isPending) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFF3B82F6).withOpacity(0.2),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                'PENDING',
                                style: TextStyle(
                                  fontSize: 9,
                                  color: Color(0xFF3B82F6),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      trailing: Text(
                        '\$${item.amount}',
                        style: TextStyle(
                          color: item.isExpense ? Colors.redAccent : Colors.greenAccent,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }
          );
        },
      ),
    );
  }

  void _showTransactionDetailsDialog(BuildContext context, String id) {
    final state = context.read<TransactionBloc>().state;
    if (state is TransactionLoaded) {
      final transaction = state.transactions.firstWhere(
        (t) => t.id == id,
        orElse: () => TransactionEntity(
          id: id,
          amount: 0.0,
          category: 'Unknown',
          date: DateTime.now(),
          isExpense: true,
        ),
      );

      if (transaction.amount == 0.0) return;

      showDialog(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            backgroundColor: const Color(0xFF1E293B),
            title: const Text('Transaction Details'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Category: ${transaction.category}', style: const TextStyle(fontSize: 16)),
                const SizedBox(height: 8),
                Text('Amount: \$${transaction.amount}', style: TextStyle(fontSize: 16, color: transaction.isExpense ? Colors.redAccent : Colors.greenAccent)),
                const SizedBox(height: 8),
                Text('Date: ${transaction.date.toLocal().toString().split(' ')[0]}', style: const TextStyle(fontSize: 14, color: Color(0xFF94A3B8))),
                const SizedBox(height: 8),
                Text('Status: ${transaction.isPending ? "Pending Sync" : "Synced"}', style: TextStyle(fontSize: 14, color: transaction.isPending ? Colors.orangeAccent : Colors.greenAccent)),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Close'),
              ),
            ],
          );
        },
      );
    }
  }

  void _showAddTransactionSheet(BuildContext context, TransactionBloc bloc) {
    final amountController = TextEditingController();
    final categoryController = TextEditingController();
    bool isExpense = true;
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1E293B),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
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
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(
                      child: Text(
                        'Add Record',
                        style: TextStyle(
                          fontSize: 20, 
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      key: const Key('add_category_field'),
                      controller: categoryController,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        labelText: 'Category',
                        labelStyle: const TextStyle(color: Colors.white60),
                        enabledBorder: OutlineInputBorder(
                          borderSide: const BorderSide(color: Color(0xFF334155)),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderSide: const BorderSide(color: Color(0xFF3B82F6)),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        errorBorder: OutlineInputBorder(
                          borderSide: const BorderSide(color: Colors.redAccent),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        focusedErrorBorder: OutlineInputBorder(
                          borderSide: const BorderSide(color: Colors.redAccent, width: 2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Category is required';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      key: const Key('add_amount_field'),
                      controller: amountController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        labelText: 'Amount (\$)',
                        labelStyle: const TextStyle(color: Colors.white60),
                        enabledBorder: OutlineInputBorder(
                          borderSide: const BorderSide(color: Color(0xFF334155)),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderSide: const BorderSide(color: Color(0xFF3B82F6)),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        errorBorder: OutlineInputBorder(
                          borderSide: const BorderSide(color: Colors.redAccent),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        focusedErrorBorder: OutlineInputBorder(
                          borderSide: const BorderSide(color: Colors.redAccent, width: 2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Amount is required';
                        }
                        final amount = double.tryParse(value);
                        if (amount == null || amount <= 0) {
                          return 'Enter a valid amount greater than 0';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        FilterChip(
                          key: const Key('expense_chip'),
                          label: const Text('Expense'),
                          labelStyle: TextStyle(
                            color: isExpense ? Colors.white : Colors.white60,
                            fontWeight: FontWeight.bold,
                          ),
                          selected: isExpense,
                          selectedColor: const Color(0xFFEF4444).withOpacity(0.3),
                          checkmarkColor: Colors.white,
                          onSelected: (_) => setSheetState(() => isExpense = true),
                        ),
                        const SizedBox(width: 16),
                        FilterChip(
                          key: const Key('income_chip'),
                          label: const Text('Income'),
                          labelStyle: TextStyle(
                            color: !isExpense ? Colors.white : Colors.white60,
                            fontWeight: FontWeight.bold,
                          ),
                          selected: !isExpense,
                          selectedColor: const Color(0xFF10B981).withOpacity(0.3),
                          checkmarkColor: Colors.white,
                          onSelected: (_) => setSheetState(() => isExpense = false),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      key: const Key('save_record_button'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF3B82F6),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: () {
                        if (formKey.currentState!.validate()) {
                          final amount = double.parse(amountController.text.trim());
                          final category = categoryController.text.trim();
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
                      child: const Text(
                        'Save',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}