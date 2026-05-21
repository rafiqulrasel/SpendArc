import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import '../../objectbox.g.dart';
import '../../data/models/transaction_model.dart';
import '../../data/models/pending_sync_action.dart';
import '../../data/sources/transaction_remote_ds.dart';

class SyncIsolateWorker {
  // Executes Outbox Sync Queue in background Isolate:
  static Future<void> runSyncQueue(ByteData storeReference, List<PendingSyncAction> pendingActions, String customDocsDirPath) async {
    if (pendingActions.isEmpty) return;
    await compute(_executeSyncQueue, _SyncQueueParams(storeReference, pendingActions, customDocsDirPath));
  }

  // Executes Cache-Remote Data Diffing in background Isolate:
  static Future<void> runDataDiffing(ByteData storeReference, List<TransactionModel> remoteTransactions, String customDocsDirPath) async {
    await compute(_executeDataDiffing, _DataDiffingParams(storeReference, remoteTransactions, customDocsDirPath));
  }
}

class _SyncQueueParams {
  final ByteData storeReference;
  final List<PendingSyncAction> pendingActions;
  final String customDocsDirPath;
  _SyncQueueParams(this.storeReference, this.pendingActions, this.customDocsDirPath);
}

class _DataDiffingParams {
  final ByteData storeReference;
  final List<TransactionModel> remoteTransactions;
  final String customDocsDirPath;
  _DataDiffingParams(this.storeReference, this.remoteTransactions, this.customDocsDirPath);
}

// Low-level background worker executing Outbox Sync Queue
Future<void> _executeSyncQueue(_SyncQueueParams params) async {
  final store = Store.fromReference(getObjectBoxModel(), params.storeReference);
  final actionBox = store.box<PendingSyncAction>();
  final transactionBox = store.box<TransactionModel>();
  
  final parentDir = params.customDocsDirPath;
  final remoteClient = TransactionRemoteDataSource(customDocsDirPath: parentDir);

  for (var action in params.pendingActions) {
    try {
      if (action.actionType == 'DELETE') {
        await remoteClient.deleteRemoteTransaction(action.remoteId);
        await _deleteMockRemoteTransaction(parentDir, action.remoteId);
        actionBox.remove(action.obId);
      } else if (action.actionType == 'ADD' && action.transactionJson != null) {
        // Query to find local record
        final query = transactionBox.query(TransactionModel_.remoteId.equals(action.remoteId)).build();
        final localRecord = query.findFirst();
        query.close();
        
        if (localRecord != null) {
          await _addMockRemoteTransaction(parentDir, localRecord);

          localRecord.isPending = false;
          transactionBox.put(localRecord);
        }
        
        actionBox.remove(action.obId);
      }
    } catch (e) {
      debugPrint("Background outbox sync worker failed: $e");
    }
  }

  store.close();
}

// Low-level background worker performing Cache-Remote Diff Sync:
Future<void> _executeDataDiffing(_DataDiffingParams params) async {
  final store = Store.fromReference(getObjectBoxModel(), params.storeReference);
  final transactionBox = store.box<TransactionModel>();
  final actionBox = store.box<PendingSyncAction>();

  final localList = transactionBox.getAll();
  final remoteList = params.remoteTransactions;

  final localMap = {for (var t in localList) t.remoteId: t};
  final remoteMap = {for (var t in remoteList) t.remoteId: t};

  final List<TransactionModel> toPut = [];
  final List<int> toRemoveObIds = [];

  // Query pending DELETE actions to avoid pulling back deleted items during outbox sync lags:
  final pendingDeletes = actionBox
      .query(PendingSyncAction_.actionType.equals('DELETE'))
      .build()
      .find()
      .map((a) => a.remoteId)
      .toSet();

  for (var remoteItem in remoteList) {
    if (pendingDeletes.contains(remoteItem.remoteId)) {
      continue; // Skip resurrecting deleted item since it is pending deletion
    }

    final localItem = localMap[remoteItem.remoteId];
    if (localItem == null || 
        localItem.amountValue != remoteItem.amountValue || 
        localItem.categoryName != remoteItem.categoryName || 
        localItem.isExpenseType != remoteItem.isExpenseType ||
        localItem.isPending != remoteItem.isPending) {
      
      if (localItem != null) {
        remoteItem.obId = localItem.obId; 
      }
      toPut.add(remoteItem);
    }
  }

  for (var localItem in localList) {
    if (!remoteMap.containsKey(localItem.remoteId) && !localItem.isPending) {
      toRemoveObIds.add(localItem.obId);
    }
  }

  if (toPut.isNotEmpty) {
    transactionBox.putMany(toPut);
  }
  if (toRemoveObIds.isNotEmpty) {
    transactionBox.removeMany(toRemoveObIds);
  }

  store.close();
}

// Helpers to perform persistent additions and deletions on the mock remote server file inside background isolates:
Future<void> _addMockRemoteTransaction(String parentDir, TransactionModel item) async {
  final file = File(p.join(parentDir, "spendarc_remote_mock.json"));
  List<dynamic> jsonList = [];
  if (await file.exists()) {
    try {
      jsonList = jsonDecode(await file.readAsString());
    } catch (_) {}
  }
  jsonList.removeWhere((x) => x['remoteId'] == item.remoteId);
  jsonList.add({
    'remoteId': item.remoteId,
    'amountValue': item.amountValue,
    'categoryName': item.categoryName,
    'transactionDate': item.transactionDate.toIso8601String(),
    'isExpenseType': item.isExpenseType,
  });
  await file.writeAsString(jsonEncode(jsonList));
}

Future<void> _deleteMockRemoteTransaction(String parentDir, String id) async {
  final file = File(p.join(parentDir, "spendarc_remote_mock.json"));
  if (await file.exists()) {
    List<dynamic> jsonList = [];
    try {
      jsonList = jsonDecode(await file.readAsString());
      jsonList.removeWhere((x) => x['remoteId'] == id);
      await file.writeAsString(jsonEncode(jsonList));
    } catch (_) {}
  }
}
