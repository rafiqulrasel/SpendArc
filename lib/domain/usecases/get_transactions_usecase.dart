import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import '../../core/error/failures.dart';
import '../../core/usecase/usecase.dart';
import '../entities/transaction_entity.dart';
import '../repositories/transaction_repository.dart';

@lazySingleton
class GetTransactionsUseCase extends UseCase<List<TransactionEntity>, NoParams> {
  final TransactionRepository repository;
  GetTransactionsUseCase(this.repository);

  @override
  Future<Either<Failure, List<TransactionEntity>>> call([NoParams? params]) async {
    return await repository.getTransactions();
  }
}