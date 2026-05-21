import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import '../../core/error/failures.dart';
import '../../core/usecase/usecase.dart';
import '../repositories/transaction_repository.dart';

@lazySingleton
class DeleteTransactionUseCase extends UseCase<void, String> {
  final TransactionRepository repository;
  DeleteTransactionUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(String id) async {
    return await repository.deleteTransaction(id);
  }
}