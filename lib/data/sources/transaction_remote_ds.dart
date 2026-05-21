import 'dart:convert';
import 'dart:io';
import 'package:injectable/injectable.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import '../models/transaction_model.dart';

@lazySingleton
class TransactionRemoteDataSource {
  final String? customDocsDirPath;
  TransactionRemoteDataSource({this.customDocsDirPath});

  Future<File> _getRemoteStorageFile() async {
    if (customDocsDirPath != null) {
      return File(p.join(customDocsDirPath!, "spendarc_remote_mock.json"));
    }
    final docsDir = await getApplicationDocumentsDirectory();
    return File(p.join(docsDir.path, "spendarc_remote_mock.json"));
  }

  Future<List<TransactionModel>> _loadFromDisk() async {
    try {
      final file = await _getRemoteStorageFile();
      if (await file.exists()) {
        final content = await file.readAsString();
        if (content.trim().isEmpty || content.trim() == "[]") {
          return [];
        }
        final List<dynamic> jsonList = jsonDecode(content);
        return jsonList.map((item) => TransactionModel(
          remoteId: item['remoteId'],
          amountValue: (item['amountValue'] as num).toDouble(),
          categoryName: item['categoryName'],
          transactionDate: DateTime.parse(item['transactionDate']),
          isExpenseType: item['isExpenseType'],
          isPending: false,
        )).toList();
      }
    } catch (e) {
      return []; // If file existed but parsing failed (e.g. empty or corrupted file), return empty list to prevent default mock data recreation
    }

    // Default mock data:
    final list = [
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
    await _saveToDisk(list);
    return list;
  }

  Future<void> _saveToDisk(List<TransactionModel> list) async {
    try {
      final file = await _getRemoteStorageFile();
      final jsonList = list.map((t) => {
        'remoteId': t.remoteId,
        'amountValue': t.amountValue,
        'categoryName': t.categoryName,
        'transactionDate': t.transactionDate.toIso8601String(),
        'isExpenseType': t.isExpenseType,
      }).toList();
      await file.writeAsString(jsonEncode(jsonList));
    } catch (e) {
      // Ignore writing errors
    }
  }

  Future<List<TransactionModel>> fetchRemoteTransactions() async {
    await Future.delayed(const Duration(milliseconds: 500));
    return await _loadFromDisk();
  }

  Future<void> deleteRemoteTransaction(String id) async {
    await Future.delayed(const Duration(milliseconds: 600));
    final list = await _loadFromDisk();
    list.removeWhere((item) => item.remoteId == id);
    await _saveToDisk(list);
  }
}