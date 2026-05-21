import 'package:injectable/injectable.dart';
import '../repositories/transaction_repository.dart';

@lazySingleton
class WatchTransactionsUseCase {
  final TransactionRepository repository;
  WatchTransactionsUseCase(this.repository);

  Stream<void> call() {
    return repository.watchTransactions();
  }
}
