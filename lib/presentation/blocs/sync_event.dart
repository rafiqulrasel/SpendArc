import '../../domain/entities/transaction_entity.dart';

abstract class SyncEvent {}

class TransactionBlocStateChanged extends SyncEvent {
  final List<TransactionEntity> transactions;
  final bool hasPending;
  TransactionBlocStateChanged({required this.transactions, required this.hasPending});
}

class TriggerManualSync extends SyncEvent {}
