import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import '../../domain/entities/transaction_entity.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../sources/transaction_local_ds.dart';
import '../sources/transaction_remote_ds.dart';
import '../models/transaction_model.dart';

@LazySingleton(as: TransactionRepository)
class TransactionRepositoryImpl implements TransactionRepository {
  final TransactionLocalDataSource localDS;
  final TransactionRemoteDataSource remoteDS;

  TransactionRepositoryImpl(this.localDS, this.remoteDS);

  @override
  Future<Either<String, List<TransactionEntity>>> getTransactions() async {
    try {
      final localData = localDS.getCachedTransactions();
      if (localData.isNotEmpty) {
        return Either.right(localData);
      }
      final remoteData = await remoteDS.fetchRemoteTransactions();
      localDS.cacheTransactions(remoteData);
      return Either.right(remoteData);
    } catch (e) {
      return Either.left("Failed to load records");
    }
  }

  @override
  Future<Either<String, void>> deleteTransaction(String id) async {
    try {
      localDS.deleteCachedTransaction(id);
      await remoteDS.deleteRemoteTransaction(id);
      return Either.right(null);
    } catch (e) {
      return Either.left(e.toString());
    }
  }

  @override
  Future<Either<String, void>> addTransaction(TransactionEntity transaction) async {
    try {
      final model = TransactionModel.fromEntity(transaction);
      localDS.cacheSingleTransaction(model);
      return Either.right(null);
    } catch (e) {
      return Either.left("Failed to persist local record");
    }
  }
}