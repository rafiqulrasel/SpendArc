import 'package:fpdart/fpdart.dart';
import '../entities/transaction_entity.dart';

abstract class TransactionRepository {
  Future<Either<String, List<TransactionEntity>>> getTransactions();
  Future<Either<String, void>> deleteTransaction(String id);
  Future<Either<String, void>> addTransaction(TransactionEntity transaction);
}