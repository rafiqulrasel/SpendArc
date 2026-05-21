import 'dart:math';
import 'package:injectable/injectable.dart';
import '../models/transaction_model.dart';

@lazySingleton
class TransactionRemoteDataSource {
  final List<TransactionModel> _mockServerStorage = [
    TransactionModel(
      remoteId: '1',
      amountValue: 120.0,
      categoryName: 'Food',
      transactionDate: DateTime.now().subtract(const Duration(days: 1)),
      isExpenseType: true,
    ),
    TransactionModel(
      remoteId: '2',
      amountValue: 2500.0,
      categoryName: 'Salary',
      transactionDate: DateTime.now().subtract(const Duration(days: 2)),
      isExpenseType: false,
    ),
    TransactionModel(
      remoteId: '3',
      amountValue: 95.0,
      categoryName: 'Transport',
      transactionDate: DateTime.now(),
      isExpenseType: true,
    ),
    TransactionModel(
      remoteId: '4',
      amountValue: 350.0,
      categoryName: 'Shopping',
      transactionDate: DateTime.now(),
      isExpenseType: true,
    ),
  ];

  Future<List<TransactionModel>> fetchRemoteTransactions() async {
    await Future.delayed(const Duration(milliseconds: 500));
    return List.from(_mockServerStorage);
  }

  Future<void> deleteRemoteTransaction(String id) async {
    await Future.delayed(const Duration(milliseconds: 600));
    if (Random().nextDouble() < 0.20) {
      throw Exception("Network Sync Failed");
    }
    _mockServerStorage.removeWhere((item) => item.remoteId == id);
  }
}