import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import '../repositories/transaction_repository.dart';

@lazySingleton
class DeleteTransactionUseCase {
  final TransactionRepository repository;
  DeleteTransactionUseCase(this.repository);

  Future<Either<String, void>> call(String id) async {
    return await repository.deleteTransaction(id);
  }
}