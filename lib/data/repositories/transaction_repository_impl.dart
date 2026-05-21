import 'dart:convert';
import 'dart:io';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import '../../core/error/failures.dart';
import '../../domain/entities/transaction_entity.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../models/pending_sync_action.dart';
import '../sources/transaction_local_ds.dart';
import '../sources/transaction_remote_ds.dart';
import '../models/transaction_model.dart';
import '../../core/services/sync_isolate_worker.dart';

@LazySingleton(as: TransactionRepository)
class TransactionRepositoryImpl implements TransactionRepository {
  final TransactionLocalDataSource localDS;
  final TransactionRemoteDataSource remoteDS;

  TransactionRepositoryImpl(this.localDS, this.remoteDS);

  Future<bool> _isInitialized() async {
    final docsDir = await getApplicationDocumentsDirectory();
    final file = File(p.join(docsDir.path, "spendarc_initialized.flag"));
    return await file.exists();
  }

  Future<void> _markInitialized() async {
    final docsDir = await getApplicationDocumentsDirectory();
    final file = File(p.join(docsDir.path, "spendarc_initialized.flag"));
    if (!await file.exists()) {
      await file.create();
    }
  }

  @override
  Future<Either<Failure, List<TransactionEntity>>> getTransactions() async {
    try {
      final localData = localDS.getCachedTransactions();
      final initialized = await _isInitialized();
      
      // If we have already initialized once, or the database is not empty:
      if (initialized || localData.isNotEmpty) {
        if (!initialized) {
          await _markInitialized();
        }
        
        // Only trigger background diff if the outbox sync queue is empty to prevent concurrency race conditions:
        final pendingActions = localDS.store.box<PendingSyncAction>().getAll();
        if (pendingActions.isEmpty) {
          _triggerBackgroundDiff();
        }
        
        return Either.right(localData);
      }
      
      // First-time Remote Fetch & Hydrate Cache:
      final remoteData = await remoteDS.fetchRemoteTransactions();
      localDS.cacheTransactions(remoteData);
      await _markInitialized();
      
      return Either.right(remoteData);
    } catch (e) {
      return Either.left(CacheFailure("Failed to load records: ${e.toString()}"));
    }
  }

  @override
  Future<Either<Failure, void>> deleteTransaction(String id) async {
    try {
      // 1. Remove from local cache instantly
      localDS.deleteCachedTransaction(id);
      
      // 2. Queue DELETE action in persistent local Outbox Write Queue
      final pendingAction = PendingSyncAction(
        actionType: 'DELETE',
        remoteId: id,
      );
      localDS.store.box<PendingSyncAction>().put(pendingAction);

      // 3. Trigger asynchronous outbox processor and await its execution
      await _triggerBackgroundSyncQueue();

      return Either.right(null);
    } catch (e) {
      return Either.left(ServerFailure("Queue sync failed, transaction restored: ${e.toString()}"));
    }
  }

  @override
  Future<Either<Failure, void>> addTransaction(TransactionEntity transaction) async {
    try {
      final model = TransactionModel.fromEntity(transaction);
      model.isPending = true; // Mark as pending offline sync

      // 1. Save to local cache instantly
      localDS.cacheSingleTransaction(model);
      
      // 2. Queue ADD action in persistent local Outbox Write Queue
      final serializedJson = jsonEncode({
        'remoteId': model.remoteId,
        'amountValue': model.amountValue,
        'categoryName': model.categoryName,
        'transactionDate': model.transactionDate.toIso8601String(),
        'isExpenseType': model.isExpenseType,
      });

      final pendingAction = PendingSyncAction(
        actionType: 'ADD',
        remoteId: model.remoteId,
        transactionJson: serializedJson,
      );
      localDS.store.box<PendingSyncAction>().put(pendingAction);

      // 3. Trigger asynchronous outbox processor and await its execution
      await _triggerBackgroundSyncQueue();

      return Either.right(null);
    } catch (e) {
      return Either.left(CacheFailure("Failed to persist local record: ${e.toString()}"));
    }
  }

  // Asynchronous outbox processor triggering background Isolate syncing
  Future<void> _triggerBackgroundSyncQueue() async {
    final storeRef = localDS.store.reference;
    final pendingActions = localDS.store.box<PendingSyncAction>().getAll();
    if (pendingActions.isNotEmpty) {
      final docsDir = await getApplicationDocumentsDirectory();
      await SyncIsolateWorker.runSyncQueue(storeRef, pendingActions, docsDir.path);
    }
  }

  // Asynchronous data diff worker triggering background Isolate comparisons
  void _triggerBackgroundDiff() async {
    try {
      final remoteData = await remoteDS.fetchRemoteTransactions();
      final storeRef = localDS.store.reference;
      final docsDir = await getApplicationDocumentsDirectory();
      await SyncIsolateWorker.runDataDiffing(storeRef, remoteData, docsDir.path);
    } catch (e) {
      // Ignore background diff failures (e.g. offline state)
    }
  }

  @override
  Stream<void> watchTransactions() {
    return localDS.store.box<TransactionModel>().query().watch();
  }
}