import 'package:objectbox/objectbox.dart';

@Entity()
class PendingSyncAction {
  @Id()
  int obId = 0;
  
  late String actionType; // 'ADD' or 'DELETE'
  late String remoteId;
  String? transactionJson; // Serialized JSON data for ADD actions
  
  PendingSyncAction({
    this.obId = 0,
    required this.actionType,
    required this.remoteId,
    this.transactionJson,
  });
}
