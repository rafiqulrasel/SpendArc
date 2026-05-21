import 'package:equatable/equatable.dart';

abstract class SyncState extends Equatable {
  const SyncState();
  @override
  List<Object?> get props => [];
}

class SyncInitial extends SyncState {
  const SyncInitial();
}

class SyncInProgress extends SyncState {
  const SyncInProgress();
}

class SyncSuccess extends SyncState {
  final int syncedCount;
  const SyncSuccess(this.syncedCount);

  @override
  List<Object?> get props => [syncedCount];
}

class SyncFailure extends SyncState {
  final String errorMessage;
  const SyncFailure(this.errorMessage);

  @override
  List<Object?> get props => [errorMessage];
}
