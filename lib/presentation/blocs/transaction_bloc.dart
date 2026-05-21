import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import '../../domain/entities/transaction_entity.dart';
import '../../domain/usecases/get_transactions_usecase.dart';
import '../../domain/usecases/delete_transaction_usecase.dart';
import '../../domain/usecases/add_transaction_usecase.dart';
import 'transaction_event.dart';
import 'transaction_state.dart';

@injectable
class TransactionBloc extends Bloc<TransactionEvent, TransactionState> {
  final GetTransactionsUseCase getTransactionsUseCase;
  final DeleteTransactionUseCase deleteTransactionUseCase;
  final AddTransactionUseCase addTransactionUseCase;

  TransactionBloc({
    required this.getTransactionsUseCase,
    required this.deleteTransactionUseCase,
    required this.addTransactionUseCase,
  }) : super(TransactionInitial()) {
    on<LoadTransactions>(_onLoadTransactions);
    on<DeleteTransactionOptimistic>(_onDeleteTransaction);
    on<AddTransactionLocal>(_onAddTransactionLocal);
  }

  Future<void> _onLoadTransactions(LoadTransactions event, Emitter<TransactionState> emit) async {
    emit(TransactionLoading());
    final result = await getTransactionsUseCase();
    result.fold(
          (fail) => emit(TransactionError(fail)),
          (data) => emit(TransactionLoaded(data)),
    );
  }

  Future<void> _onDeleteTransaction(DeleteTransactionOptimistic event, Emitter<TransactionState> emit) async {
    if (state is TransactionLoaded) {
      final currentState = state as TransactionLoaded;
      final oldList = currentState.transactions;

      final newList = oldList.where((t) => t.id != event.id).toList();
      emit(TransactionLoaded(newList));

      final result = await deleteTransactionUseCase(event.id);
      result.fold(
            (error) {
          emit(TransactionLoaded(oldList, rollbackMessage: "Sync Timeout. Record Restored."));
        },
            (_) => null,
      );
    }
  }

  Future<void> _onAddTransactionLocal(AddTransactionLocal event, Emitter<TransactionState> emit) async {
    if (state is TransactionLoaded) {
      final currentState = state as TransactionLoaded;

      final newEntity = TransactionEntity(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        amount: event.amount,
        category: event.category,
        date: DateTime.now(),
        isExpense: event.isExpense,
      );

      final result = await addTransactionUseCase(newEntity);

      result.fold(
            (fail) => null,
            (_) {
          final updatedList = List<TransactionEntity>.from(currentState.transactions)..add(newEntity);
          emit(TransactionLoaded(updatedList));
        },
      );
    }
  }
}