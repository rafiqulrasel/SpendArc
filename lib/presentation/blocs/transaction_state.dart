import '../../core/error/failures.dart';
import '../../domain/entities/transaction_entity.dart';

abstract class TransactionState {}
class TransactionInitial extends TransactionState {}
class TransactionLoading extends TransactionState {}
class TransactionLoaded extends TransactionState {
  final List<TransactionEntity> transactions;
  final double monthlyBudget;
  final String? rollbackMessage;

  TransactionLoaded(
      this.transactions, {
        this.monthlyBudget = 5000.0,
        this.rollbackMessage,
      });
}
class TransactionError extends TransactionState {
  final Failure failure;
  TransactionError(this.failure);
}