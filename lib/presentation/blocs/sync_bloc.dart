import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'transaction_bloc.dart';
import 'transaction_state.dart';
import 'sync_event.dart';
import 'sync_state.dart';

@injectable
class SyncBloc extends Bloc<SyncEvent, SyncState> {
  final TransactionBloc transactionBloc;
  late final StreamSubscription _transactionSubscription;

  SyncBloc({required this.transactionBloc}) : super(const SyncInitial()) {
    on<TransactionBlocStateChanged>(_onTransactionStateChanged);
    on<TriggerManualSync>(_onTriggerManualSync);

    // Stream-based inter-bloc communication:
    _transactionSubscription = transactionBloc.stream.listen((state) {
      if (state is TransactionLoaded) {
        final hasPending = state.transactions.any((t) => t.isPending);
        add(TransactionBlocStateChanged(
          transactions: state.transactions,
          hasPending: hasPending,
        ));
      }
    });
  }

  Future<void> _onTransactionStateChanged(
      TransactionBlocStateChanged event, Emitter<SyncState> emit) async {
    if (event.hasPending) {
      emit(const SyncInProgress());
    } else {
      emit(SyncSuccess(event.transactions.length));
    }
  }

  Future<void> _onTriggerManualSync(
      TriggerManualSync event, Emitter<SyncState> emit) async {
    emit(const SyncInProgress());
    await Future.delayed(const Duration(seconds: 1));
    if (transactionBloc.state is TransactionLoaded) {
      final loaded = transactionBloc.state as TransactionLoaded;
      emit(SyncSuccess(loaded.transactions.length));
    } else {
      emit(const SyncFailure("Failed to synchronize with remote server"));
    }
  }

  @override
  Future<void> close() async {
    // Proper disposal of StreamSubscription to prevent memory leaks:
    await _transactionSubscription.cancel();
    return super.close();
  }
}
