import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import '../../core/usecase/usecase.dart';
import '../../domain/entities/transaction_entity.dart';
import '../../domain/usecases/get_transactions_usecase.dart';
import '../../domain/usecases/delete_transaction_usecase.dart';
import '../../domain/usecases/add_transaction_usecase.dart';
import '../../domain/usecases/watch_transactions_usecase.dart';
import 'transaction_event.dart';
import 'transaction_state.dart';

@injectable
class TransactionBloc extends Bloc<TransactionEvent, TransactionState> {
  final GetTransactionsUseCase getTransactionsUseCase;
  final DeleteTransactionUseCase deleteTransactionUseCase;
  final AddTransactionUseCase addTransactionUseCase;
  final WatchTransactionsUseCase watchTransactionsUseCase;
  late final StreamSubscription<void> _watchSubscription;

  TransactionBloc({
    required this.getTransactionsUseCase,
    required this.deleteTransactionUseCase,
    required this.addTransactionUseCase,
    required this.watchTransactionsUseCase,
  }) : super(TransactionInitial()) {
    on<LoadTransactions>(_onLoadTransactions);
    on<DeleteTransactionOptimistic>(_onDeleteTransaction);
    on<AddTransactionLocal>(_onAddTransactionLocal);

    on<_OnTransactionsDatabaseUpdated>((event, emit) {
      if (state is TransactionLoaded) {
        final currentState = state as TransactionLoaded;
        emit(TransactionLoaded(event.transactions, monthlyBudget: currentState.monthlyBudget));
      } else {
        emit(TransactionLoaded(event.transactions));
      }
    });

    // Watch cache mutations and trigger automatic BLoC state updates:
    _watchSubscription = watchTransactionsUseCase().listen((_) {
      getTransactionsUseCase(NoParams()).then((result) {
        result.fold(
          (_) => null,
          (data) {
            if (!isClosed) {
              add(_OnTransactionsDatabaseUpdated(data));
            }
          },
        );
      });
    });
  }

  Future<void> _onLoadTransactions(LoadTransactions event, Emitter<TransactionState> emit) async {
    emit(TransactionLoading());
    final result = await getTransactionsUseCase(NoParams());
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
      emit(TransactionLoaded(newList, monthlyBudget: currentState.monthlyBudget));

      final result = await deleteTransactionUseCase(event.id);
      result.fold(
        (error) {
          emit(TransactionLoaded(oldList, monthlyBudget: currentState.monthlyBudget, rollbackMessage: error.message));
        },
        (_) => null,
      );
    }
  }

  Future<void> _onAddTransactionLocal(AddTransactionLocal event, Emitter<TransactionState> emit) async {
    if (state is TransactionLoaded) {
      final currentState = state as TransactionLoaded;
      final oldList = currentState.transactions;

      // Optimistic Addition:
      final temporaryId = "temp_${DateTime.now().millisecondsSinceEpoch}";
      final newEntity = TransactionEntity(
        id: temporaryId,
        amount: event.amount,
        category: event.category,
        date: DateTime.now(),
        isExpense: event.isExpense,
        isPending: true, // Marked as pending/optimistic
      );

      final optimisticList = List<TransactionEntity>.from(oldList)..add(newEntity);
      emit(TransactionLoaded(optimisticList, monthlyBudget: currentState.monthlyBudget));

      final result = await addTransactionUseCase(newEntity);

      await result.fold(
        (fail) async {
          // Rollback on failure:
          emit(TransactionLoaded(oldList, monthlyBudget: currentState.monthlyBudget, rollbackMessage: "Failed to persist transaction. Reverted."));
        },
        (_) async {
          // Confirm transaction by reloading directly from database:
          final loadResult = await getTransactionsUseCase(NoParams());
          loadResult.fold(
            (_) {
              // Fallback to confirmed memory list:
              final confirmedList = optimisticList.map((t) {
                if (t.id == temporaryId) {
                  return t.copyWith(isPending: false);
                }
                return t;
              }).toList();
              if (!isClosed) {
                emit(TransactionLoaded(confirmedList, monthlyBudget: currentState.monthlyBudget));
              }
            },
            (data) {
              if (!isClosed) {
                emit(TransactionLoaded(data, monthlyBudget: currentState.monthlyBudget));
              }
            },
          );
        },
      );
    }
  }

  @override
  Future<void> close() async {
    await _watchSubscription.cancel();
    return super.close();
  }
}

class _OnTransactionsDatabaseUpdated extends TransactionEvent {
  final List<TransactionEntity> transactions;
  _OnTransactionsDatabaseUpdated(this.transactions);
}