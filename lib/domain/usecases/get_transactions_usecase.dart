import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import '../entities/transaction_entity.dart';
import '../repositories/transaction_repository.dart';

@lazySingleton
class GetTransactionsUseCase {
  final TransactionRepository repository;
  GetTransactionsUseCase(this.repository);

  Future<Either<String, List<TransactionEntity>>> call() async {
    return await repository.getTransactions();
  }
}