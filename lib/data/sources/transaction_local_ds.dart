import 'package:injectable/injectable.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import '../../objectbox.g.dart';
import '../models/transaction_model.dart';

@singleton
class TransactionLocalDataSource {
  late final Store store;

  TransactionLocalDataSource._create(this.store);

  @factoryMethod
  @preResolve
  static Future<TransactionLocalDataSource> init() async {
    final docsDir = await getApplicationDocumentsDirectory();
    final storePath = p.join(docsDir.path, "spendarc_db");
    final store = await openStore(directory: storePath);
    return TransactionLocalDataSource._create(store);
  }

  List<TransactionModel> getCachedTransactions() {
    return store.box<TransactionModel>().getAll();
  }

  void cacheTransactions(List<TransactionModel> transactions) {
    store.box<TransactionModel>().putMany(transactions);
  }

  void cacheSingleTransaction(TransactionModel transaction) {
    store.box<TransactionModel>().put(transaction);
  }

  void deleteCachedTransaction(String id) {
    final box = store.box<TransactionModel>();
    final query = box.query(TransactionModel_.remoteId.equals(id)).build();
    final result = query.findFirst();
    query.close();
    if (result != null) {
      box.remove(result.obId);
    }
  }
}