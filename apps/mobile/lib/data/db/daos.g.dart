// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'daos.dart';

// ignore_for_file: type=lint
mixin _$EventsDaoMixin on DatabaseAccessor<AppDatabase> {
  $EventsTable get events => attachedDatabase.events;
  $OutboxTable get outbox => attachedDatabase.outbox;
  EventsDaoManager get managers => EventsDaoManager(this);
}

class EventsDaoManager {
  final _$EventsDaoMixin _db;
  EventsDaoManager(this._db);
  $$EventsTableTableManager get events =>
      $$EventsTableTableManager(_db.attachedDatabase, _db.events);
  $$OutboxTableTableManager get outbox =>
      $$OutboxTableTableManager(_db.attachedDatabase, _db.outbox);
}

mixin _$DeviceStateDaoMixin on DatabaseAccessor<AppDatabase> {
  $DeviceStatesTable get deviceStates => attachedDatabase.deviceStates;
  DeviceStateDaoManager get managers => DeviceStateDaoManager(this);
}

class DeviceStateDaoManager {
  final _$DeviceStateDaoMixin _db;
  DeviceStateDaoManager(this._db);
  $$DeviceStatesTableTableManager get deviceStates =>
      $$DeviceStatesTableTableManager(_db.attachedDatabase, _db.deviceStates);
}

mixin _$OutboxDaoMixin on DatabaseAccessor<AppDatabase> {
  $OutboxTable get outbox => attachedDatabase.outbox;
  OutboxDaoManager get managers => OutboxDaoManager(this);
}

class OutboxDaoManager {
  final _$OutboxDaoMixin _db;
  OutboxDaoManager(this._db);
  $$OutboxTableTableManager get outbox =>
      $$OutboxTableTableManager(_db.attachedDatabase, _db.outbox);
}

mixin _$SyncLogDaoMixin on DatabaseAccessor<AppDatabase> {
  $SyncLogTable get syncLog => attachedDatabase.syncLog;
  SyncLogDaoManager get managers => SyncLogDaoManager(this);
}

class SyncLogDaoManager {
  final _$SyncLogDaoMixin _db;
  SyncLogDaoManager(this._db);
  $$SyncLogTableTableManager get syncLog =>
      $$SyncLogTableTableManager(_db.attachedDatabase, _db.syncLog);
}

mixin _$SyncHistoryDaoMixin on DatabaseAccessor<AppDatabase> {
  $SyncHistoryTable get syncHistory => attachedDatabase.syncHistory;
  SyncHistoryDaoManager get managers => SyncHistoryDaoManager(this);
}

class SyncHistoryDaoManager {
  final _$SyncHistoryDaoMixin _db;
  SyncHistoryDaoManager(this._db);
  $$SyncHistoryTableTableManager get syncHistory =>
      $$SyncHistoryTableTableManager(_db.attachedDatabase, _db.syncHistory);
}

mixin _$PauseDaoMixin on DatabaseAccessor<AppDatabase> {
  $SessionsTable get sessions => attachedDatabase.sessions;
  $CheckinsTable get checkins => attachedDatabase.checkins;
  $OutboxTable get outbox => attachedDatabase.outbox;
  PauseDaoManager get managers => PauseDaoManager(this);
}

class PauseDaoManager {
  final _$PauseDaoMixin _db;
  PauseDaoManager(this._db);
  $$SessionsTableTableManager get sessions =>
      $$SessionsTableTableManager(_db.attachedDatabase, _db.sessions);
  $$CheckinsTableTableManager get checkins =>
      $$CheckinsTableTableManager(_db.attachedDatabase, _db.checkins);
  $$OutboxTableTableManager get outbox =>
      $$OutboxTableTableManager(_db.attachedDatabase, _db.outbox);
}

mixin _$ConsentsDaoMixin on DatabaseAccessor<AppDatabase> {
  $ConsentsTable get consents => attachedDatabase.consents;
  $OutboxTable get outbox => attachedDatabase.outbox;
  ConsentsDaoManager get managers => ConsentsDaoManager(this);
}

class ConsentsDaoManager {
  final _$ConsentsDaoMixin _db;
  ConsentsDaoManager(this._db);
  $$ConsentsTableTableManager get consents =>
      $$ConsentsTableTableManager(_db.attachedDatabase, _db.consents);
  $$OutboxTableTableManager get outbox =>
      $$OutboxTableTableManager(_db.attachedDatabase, _db.outbox);
}
