import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:workmanager/workmanager.dart';
import '../../objectbox.g.dart';
import '../../data/models/pending_sync_action.dart';
import '../../data/models/transaction_model.dart';
import '../../data/sources/transaction_remote_ds.dart';

const String backgroundSyncTaskName = "spendarc_background_sync";

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();
    
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final storePath = p.join(docsDir.path, "spendarc_db");
      final store = await openStore(directory: storePath);

      final actionBox = store.box<PendingSyncAction>();
      final transactionBox = store.box<TransactionModel>();
      final pendingActions = actionBox.getAll();

      if (pendingActions.isEmpty) {
        store.close();
        return Future.value(true);
      }

      final remoteClient = TransactionRemoteDataSource(customDocsDirPath: docsDir.path);

      for (var action in pendingActions) {
        try {
          if (action.actionType == 'DELETE') {
            await remoteClient.deleteRemoteTransaction(action.remoteId);
            actionBox.remove(action.obId);
          } else if (action.actionType == 'ADD' && action.transactionJson != null) {
            final query = transactionBox.query(TransactionModel_.remoteId.equals(action.remoteId)).build();
            final localRecord = query.findFirst();
            query.close();
            
            if (localRecord != null) {
              localRecord.isPending = false;
              transactionBox.put(localRecord);
            }
            
            actionBox.remove(action.obId);
          }
        } catch (e) {
          debugPrint("Background Workmanager sync failed: $e");
        }
      }

      store.close();
      return Future.value(true);
    } catch (e) {
      debugPrint("Background Workmanager task error: $e");
      return Future.value(false);
    }
  });
}

class BackgroundSyncManager {
  static Future<void> initialize() async {
    await Workmanager().initialize(
      callbackDispatcher,
      isInDebugMode: kDebugMode,
    );
  }

  static Future<void> schedulePeriodicSync() async {
    await Workmanager().registerPeriodicTask(
      "1",
      backgroundSyncTaskName,
      frequency: const Duration(minutes: 15),
      constraints: Constraints(
        networkType: NetworkType.connected,
      ),
    );
  }
}
