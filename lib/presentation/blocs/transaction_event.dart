abstract class TransactionEvent {}
class LoadTransactions extends TransactionEvent {}
class DeleteTransactionOptimistic extends TransactionEvent {
  final String id;
  DeleteTransactionOptimistic(this.id);
}
class AddTransactionLocal extends TransactionEvent {
  final double amount;
  final String category;
  final bool isExpense;
  AddTransactionLocal({required this.amount, required this.category, required this.isExpense});
}