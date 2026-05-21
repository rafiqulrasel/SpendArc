import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import '../entities/transaction_entity.dart';
import '../repositories/transaction_repository.dart';

@lazySingleton
class AddTransactionUseCase {
  final TransactionRepository repository;
  AddTransactionUseCase(this.repository);

  Future<Either<String, void>> call(TransactionEntity transaction) async {
    return await repository.addTransaction(transaction);
  }
}