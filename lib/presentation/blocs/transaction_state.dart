import '../../domain/entities/transaction_entity.dart';

abstract class TransactionState {}
class TransactionInitial extends TransactionState {}
class TransactionLoading extends TransactionState {}
class TransactionLoaded extends TransactionState {
  final List<TransactionEntity> transactions;
  final String? rollbackMessage;
  TransactionLoaded(this.transactions, {this.rollbackMessage});
}
class TransactionError extends TransactionState {
  final String message;
  TransactionError(this.message);
}