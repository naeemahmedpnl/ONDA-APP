// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $EventsTable extends Events with TableInfo<$EventsTable, EventRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EventsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _eventIdMeta = const VerificationMeta(
    'eventId',
  );
  @override
  late final GeneratedColumn<String> eventId = GeneratedColumn<String>(
    'event_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _epochMeta = const VerificationMeta('epoch');
  @override
  late final GeneratedColumn<int> epoch = GeneratedColumn<int>(
    'epoch',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _seqMeta = const VerificationMeta('seq');
  @override
  late final GeneratedColumn<int> seq = GeneratedColumn<int>(
    'seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('change_detected'),
  );
  static const VerificationMeta _deviceTimeMsMeta = const VerificationMeta(
    'deviceTimeMs',
  );
  @override
  late final GeneratedColumn<int> deviceTimeMs = GeneratedColumn<int>(
    'device_time_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _correctedTimeMsMeta = const VerificationMeta(
    'correctedTimeMs',
  );
  @override
  late final GeneratedColumn<int> correctedTimeMs = GeneratedColumn<int>(
    'corrected_time_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _receivedAtMsMeta = const VerificationMeta(
    'receivedAtMs',
  );
  @override
  late final GeneratedColumn<int> receivedAtMs = GeneratedColumn<int>(
    'received_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('live'),
  );
  static const VerificationMeta _handledMeta = const VerificationMeta(
    'handled',
  );
  @override
  late final GeneratedColumn<String> handled = GeneratedColumn<String>(
    'handled',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('none'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    eventId,
    deviceId,
    epoch,
    seq,
    kind,
    deviceTimeMs,
    correctedTimeMs,
    receivedAtMs,
    source,
    handled,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'events';
  @override
  VerificationContext validateIntegrity(
    Insertable<EventRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('event_id')) {
      context.handle(
        _eventIdMeta,
        eventId.isAcceptableOrUnknown(data['event_id']!, _eventIdMeta),
      );
    } else if (isInserting) {
      context.missing(_eventIdMeta);
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('epoch')) {
      context.handle(
        _epochMeta,
        epoch.isAcceptableOrUnknown(data['epoch']!, _epochMeta),
      );
    } else if (isInserting) {
      context.missing(_epochMeta);
    }
    if (data.containsKey('seq')) {
      context.handle(
        _seqMeta,
        seq.isAcceptableOrUnknown(data['seq']!, _seqMeta),
      );
    } else if (isInserting) {
      context.missing(_seqMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    }
    if (data.containsKey('device_time_ms')) {
      context.handle(
        _deviceTimeMsMeta,
        deviceTimeMs.isAcceptableOrUnknown(
          data['device_time_ms']!,
          _deviceTimeMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_deviceTimeMsMeta);
    }
    if (data.containsKey('corrected_time_ms')) {
      context.handle(
        _correctedTimeMsMeta,
        correctedTimeMs.isAcceptableOrUnknown(
          data['corrected_time_ms']!,
          _correctedTimeMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_correctedTimeMsMeta);
    }
    if (data.containsKey('received_at_ms')) {
      context.handle(
        _receivedAtMsMeta,
        receivedAtMs.isAcceptableOrUnknown(
          data['received_at_ms']!,
          _receivedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_receivedAtMsMeta);
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    }
    if (data.containsKey('handled')) {
      context.handle(
        _handledMeta,
        handled.isAcceptableOrUnknown(data['handled']!, _handledMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {eventId};
  @override
  EventRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EventRow(
      eventId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}event_id'],
      )!,
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
      epoch: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}epoch'],
      )!,
      seq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}seq'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      deviceTimeMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}device_time_ms'],
      )!,
      correctedTimeMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}corrected_time_ms'],
      )!,
      receivedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}received_at_ms'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      handled: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}handled'],
      )!,
    );
  }

  @override
  $EventsTable createAlias(String alias) {
    return $EventsTable(attachedDatabase, alias);
  }
}

class EventRow extends DataClass implements Insertable<EventRow> {
  final String eventId;
  final String deviceId;
  final int epoch;
  final int seq;
  final String kind;

  /// The wearable's own clock (may be wrong, kept for audit).
  final int deviceTimeMs;

  /// deviceTimeMs + clock offset measured at HELLO_OK (§6.5). Shown everywhere.
  final int correctedTimeMs;
  final int receivedAtMs;

  /// `live` (sent as it happened), `catchup` (REQ_SINCE batch) or `demo`.
  final String source;

  /// none | opened | skipped (what the participant did with the moment).
  final String handled;
  const EventRow({
    required this.eventId,
    required this.deviceId,
    required this.epoch,
    required this.seq,
    required this.kind,
    required this.deviceTimeMs,
    required this.correctedTimeMs,
    required this.receivedAtMs,
    required this.source,
    required this.handled,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['event_id'] = Variable<String>(eventId);
    map['device_id'] = Variable<String>(deviceId);
    map['epoch'] = Variable<int>(epoch);
    map['seq'] = Variable<int>(seq);
    map['kind'] = Variable<String>(kind);
    map['device_time_ms'] = Variable<int>(deviceTimeMs);
    map['corrected_time_ms'] = Variable<int>(correctedTimeMs);
    map['received_at_ms'] = Variable<int>(receivedAtMs);
    map['source'] = Variable<String>(source);
    map['handled'] = Variable<String>(handled);
    return map;
  }

  EventsCompanion toCompanion(bool nullToAbsent) {
    return EventsCompanion(
      eventId: Value(eventId),
      deviceId: Value(deviceId),
      epoch: Value(epoch),
      seq: Value(seq),
      kind: Value(kind),
      deviceTimeMs: Value(deviceTimeMs),
      correctedTimeMs: Value(correctedTimeMs),
      receivedAtMs: Value(receivedAtMs),
      source: Value(source),
      handled: Value(handled),
    );
  }

  factory EventRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EventRow(
      eventId: serializer.fromJson<String>(json['eventId']),
      deviceId: serializer.fromJson<String>(json['deviceId']),
      epoch: serializer.fromJson<int>(json['epoch']),
      seq: serializer.fromJson<int>(json['seq']),
      kind: serializer.fromJson<String>(json['kind']),
      deviceTimeMs: serializer.fromJson<int>(json['deviceTimeMs']),
      correctedTimeMs: serializer.fromJson<int>(json['correctedTimeMs']),
      receivedAtMs: serializer.fromJson<int>(json['receivedAtMs']),
      source: serializer.fromJson<String>(json['source']),
      handled: serializer.fromJson<String>(json['handled']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'eventId': serializer.toJson<String>(eventId),
      'deviceId': serializer.toJson<String>(deviceId),
      'epoch': serializer.toJson<int>(epoch),
      'seq': serializer.toJson<int>(seq),
      'kind': serializer.toJson<String>(kind),
      'deviceTimeMs': serializer.toJson<int>(deviceTimeMs),
      'correctedTimeMs': serializer.toJson<int>(correctedTimeMs),
      'receivedAtMs': serializer.toJson<int>(receivedAtMs),
      'source': serializer.toJson<String>(source),
      'handled': serializer.toJson<String>(handled),
    };
  }

  EventRow copyWith({
    String? eventId,
    String? deviceId,
    int? epoch,
    int? seq,
    String? kind,
    int? deviceTimeMs,
    int? correctedTimeMs,
    int? receivedAtMs,
    String? source,
    String? handled,
  }) => EventRow(
    eventId: eventId ?? this.eventId,
    deviceId: deviceId ?? this.deviceId,
    epoch: epoch ?? this.epoch,
    seq: seq ?? this.seq,
    kind: kind ?? this.kind,
    deviceTimeMs: deviceTimeMs ?? this.deviceTimeMs,
    correctedTimeMs: correctedTimeMs ?? this.correctedTimeMs,
    receivedAtMs: receivedAtMs ?? this.receivedAtMs,
    source: source ?? this.source,
    handled: handled ?? this.handled,
  );
  EventRow copyWithCompanion(EventsCompanion data) {
    return EventRow(
      eventId: data.eventId.present ? data.eventId.value : this.eventId,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      epoch: data.epoch.present ? data.epoch.value : this.epoch,
      seq: data.seq.present ? data.seq.value : this.seq,
      kind: data.kind.present ? data.kind.value : this.kind,
      deviceTimeMs: data.deviceTimeMs.present
          ? data.deviceTimeMs.value
          : this.deviceTimeMs,
      correctedTimeMs: data.correctedTimeMs.present
          ? data.correctedTimeMs.value
          : this.correctedTimeMs,
      receivedAtMs: data.receivedAtMs.present
          ? data.receivedAtMs.value
          : this.receivedAtMs,
      source: data.source.present ? data.source.value : this.source,
      handled: data.handled.present ? data.handled.value : this.handled,
    );
  }

  @override
  String toString() {
    return (StringBuffer('EventRow(')
          ..write('eventId: $eventId, ')
          ..write('deviceId: $deviceId, ')
          ..write('epoch: $epoch, ')
          ..write('seq: $seq, ')
          ..write('kind: $kind, ')
          ..write('deviceTimeMs: $deviceTimeMs, ')
          ..write('correctedTimeMs: $correctedTimeMs, ')
          ..write('receivedAtMs: $receivedAtMs, ')
          ..write('source: $source, ')
          ..write('handled: $handled')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    eventId,
    deviceId,
    epoch,
    seq,
    kind,
    deviceTimeMs,
    correctedTimeMs,
    receivedAtMs,
    source,
    handled,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EventRow &&
          other.eventId == this.eventId &&
          other.deviceId == this.deviceId &&
          other.epoch == this.epoch &&
          other.seq == this.seq &&
          other.kind == this.kind &&
          other.deviceTimeMs == this.deviceTimeMs &&
          other.correctedTimeMs == this.correctedTimeMs &&
          other.receivedAtMs == this.receivedAtMs &&
          other.source == this.source &&
          other.handled == this.handled);
}

class EventsCompanion extends UpdateCompanion<EventRow> {
  final Value<String> eventId;
  final Value<String> deviceId;
  final Value<int> epoch;
  final Value<int> seq;
  final Value<String> kind;
  final Value<int> deviceTimeMs;
  final Value<int> correctedTimeMs;
  final Value<int> receivedAtMs;
  final Value<String> source;
  final Value<String> handled;
  final Value<int> rowid;
  const EventsCompanion({
    this.eventId = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.epoch = const Value.absent(),
    this.seq = const Value.absent(),
    this.kind = const Value.absent(),
    this.deviceTimeMs = const Value.absent(),
    this.correctedTimeMs = const Value.absent(),
    this.receivedAtMs = const Value.absent(),
    this.source = const Value.absent(),
    this.handled = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  EventsCompanion.insert({
    required String eventId,
    required String deviceId,
    required int epoch,
    required int seq,
    this.kind = const Value.absent(),
    required int deviceTimeMs,
    required int correctedTimeMs,
    required int receivedAtMs,
    this.source = const Value.absent(),
    this.handled = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : eventId = Value(eventId),
       deviceId = Value(deviceId),
       epoch = Value(epoch),
       seq = Value(seq),
       deviceTimeMs = Value(deviceTimeMs),
       correctedTimeMs = Value(correctedTimeMs),
       receivedAtMs = Value(receivedAtMs);
  static Insertable<EventRow> custom({
    Expression<String>? eventId,
    Expression<String>? deviceId,
    Expression<int>? epoch,
    Expression<int>? seq,
    Expression<String>? kind,
    Expression<int>? deviceTimeMs,
    Expression<int>? correctedTimeMs,
    Expression<int>? receivedAtMs,
    Expression<String>? source,
    Expression<String>? handled,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (eventId != null) 'event_id': eventId,
      if (deviceId != null) 'device_id': deviceId,
      if (epoch != null) 'epoch': epoch,
      if (seq != null) 'seq': seq,
      if (kind != null) 'kind': kind,
      if (deviceTimeMs != null) 'device_time_ms': deviceTimeMs,
      if (correctedTimeMs != null) 'corrected_time_ms': correctedTimeMs,
      if (receivedAtMs != null) 'received_at_ms': receivedAtMs,
      if (source != null) 'source': source,
      if (handled != null) 'handled': handled,
      if (rowid != null) 'rowid': rowid,
    });
  }

  EventsCompanion copyWith({
    Value<String>? eventId,
    Value<String>? deviceId,
    Value<int>? epoch,
    Value<int>? seq,
    Value<String>? kind,
    Value<int>? deviceTimeMs,
    Value<int>? correctedTimeMs,
    Value<int>? receivedAtMs,
    Value<String>? source,
    Value<String>? handled,
    Value<int>? rowid,
  }) {
    return EventsCompanion(
      eventId: eventId ?? this.eventId,
      deviceId: deviceId ?? this.deviceId,
      epoch: epoch ?? this.epoch,
      seq: seq ?? this.seq,
      kind: kind ?? this.kind,
      deviceTimeMs: deviceTimeMs ?? this.deviceTimeMs,
      correctedTimeMs: correctedTimeMs ?? this.correctedTimeMs,
      receivedAtMs: receivedAtMs ?? this.receivedAtMs,
      source: source ?? this.source,
      handled: handled ?? this.handled,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (eventId.present) {
      map['event_id'] = Variable<String>(eventId.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (epoch.present) {
      map['epoch'] = Variable<int>(epoch.value);
    }
    if (seq.present) {
      map['seq'] = Variable<int>(seq.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (deviceTimeMs.present) {
      map['device_time_ms'] = Variable<int>(deviceTimeMs.value);
    }
    if (correctedTimeMs.present) {
      map['corrected_time_ms'] = Variable<int>(correctedTimeMs.value);
    }
    if (receivedAtMs.present) {
      map['received_at_ms'] = Variable<int>(receivedAtMs.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (handled.present) {
      map['handled'] = Variable<String>(handled.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EventsCompanion(')
          ..write('eventId: $eventId, ')
          ..write('deviceId: $deviceId, ')
          ..write('epoch: $epoch, ')
          ..write('seq: $seq, ')
          ..write('kind: $kind, ')
          ..write('deviceTimeMs: $deviceTimeMs, ')
          ..write('correctedTimeMs: $correctedTimeMs, ')
          ..write('receivedAtMs: $receivedAtMs, ')
          ..write('source: $source, ')
          ..write('handled: $handled, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DeviceStatesTable extends DeviceStates
    with TableInfo<$DeviceStatesTable, DeviceStateRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DeviceStatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _epochMeta = const VerificationMeta('epoch');
  @override
  late final GeneratedColumn<int> epoch = GeneratedColumn<int>(
    'epoch',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _lastAckedSeqMeta = const VerificationMeta(
    'lastAckedSeq',
  );
  @override
  late final GeneratedColumn<int> lastAckedSeq = GeneratedColumn<int>(
    'last_acked_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _bondParticipantMeta = const VerificationMeta(
    'bondParticipant',
  );
  @override
  late final GeneratedColumn<String> bondParticipant = GeneratedColumn<String>(
    'bond_participant',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastStatusJsonMeta = const VerificationMeta(
    'lastStatusJson',
  );
  @override
  late final GeneratedColumn<String> lastStatusJson = GeneratedColumn<String>(
    'last_status_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastSeenMsMeta = const VerificationMeta(
    'lastSeenMs',
  );
  @override
  late final GeneratedColumn<int> lastSeenMs = GeneratedColumn<int>(
    'last_seen_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastSyncedMsMeta = const VerificationMeta(
    'lastSyncedMs',
  );
  @override
  late final GeneratedColumn<int> lastSyncedMs = GeneratedColumn<int>(
    'last_synced_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    deviceId,
    epoch,
    lastAckedSeq,
    bondParticipant,
    lastStatusJson,
    lastSeenMs,
    lastSyncedMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'device_state';
  @override
  VerificationContext validateIntegrity(
    Insertable<DeviceStateRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('epoch')) {
      context.handle(
        _epochMeta,
        epoch.isAcceptableOrUnknown(data['epoch']!, _epochMeta),
      );
    }
    if (data.containsKey('last_acked_seq')) {
      context.handle(
        _lastAckedSeqMeta,
        lastAckedSeq.isAcceptableOrUnknown(
          data['last_acked_seq']!,
          _lastAckedSeqMeta,
        ),
      );
    }
    if (data.containsKey('bond_participant')) {
      context.handle(
        _bondParticipantMeta,
        bondParticipant.isAcceptableOrUnknown(
          data['bond_participant']!,
          _bondParticipantMeta,
        ),
      );
    }
    if (data.containsKey('last_status_json')) {
      context.handle(
        _lastStatusJsonMeta,
        lastStatusJson.isAcceptableOrUnknown(
          data['last_status_json']!,
          _lastStatusJsonMeta,
        ),
      );
    }
    if (data.containsKey('last_seen_ms')) {
      context.handle(
        _lastSeenMsMeta,
        lastSeenMs.isAcceptableOrUnknown(
          data['last_seen_ms']!,
          _lastSeenMsMeta,
        ),
      );
    }
    if (data.containsKey('last_synced_ms')) {
      context.handle(
        _lastSyncedMsMeta,
        lastSyncedMs.isAcceptableOrUnknown(
          data['last_synced_ms']!,
          _lastSyncedMsMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {deviceId};
  @override
  DeviceStateRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DeviceStateRow(
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
      epoch: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}epoch'],
      )!,
      lastAckedSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_acked_seq'],
      )!,
      bondParticipant: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bond_participant'],
      ),
      lastStatusJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_status_json'],
      ),
      lastSeenMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_seen_ms'],
      ),
      lastSyncedMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_synced_ms'],
      ),
    );
  }

  @override
  $DeviceStatesTable createAlias(String alias) {
    return $DeviceStatesTable(attachedDatabase, alias);
  }
}

class DeviceStateRow extends DataClass implements Insertable<DeviceStateRow> {
  final String deviceId;
  final int epoch;
  final int lastAckedSeq;
  final String? bondParticipant;
  final String? lastStatusJson;
  final int? lastSeenMs;

  /// When the last catch-up finished (SYNC_DONE) — drives "Last synced".
  final int? lastSyncedMs;
  const DeviceStateRow({
    required this.deviceId,
    required this.epoch,
    required this.lastAckedSeq,
    this.bondParticipant,
    this.lastStatusJson,
    this.lastSeenMs,
    this.lastSyncedMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['device_id'] = Variable<String>(deviceId);
    map['epoch'] = Variable<int>(epoch);
    map['last_acked_seq'] = Variable<int>(lastAckedSeq);
    if (!nullToAbsent || bondParticipant != null) {
      map['bond_participant'] = Variable<String>(bondParticipant);
    }
    if (!nullToAbsent || lastStatusJson != null) {
      map['last_status_json'] = Variable<String>(lastStatusJson);
    }
    if (!nullToAbsent || lastSeenMs != null) {
      map['last_seen_ms'] = Variable<int>(lastSeenMs);
    }
    if (!nullToAbsent || lastSyncedMs != null) {
      map['last_synced_ms'] = Variable<int>(lastSyncedMs);
    }
    return map;
  }

  DeviceStatesCompanion toCompanion(bool nullToAbsent) {
    return DeviceStatesCompanion(
      deviceId: Value(deviceId),
      epoch: Value(epoch),
      lastAckedSeq: Value(lastAckedSeq),
      bondParticipant: bondParticipant == null && nullToAbsent
          ? const Value.absent()
          : Value(bondParticipant),
      lastStatusJson: lastStatusJson == null && nullToAbsent
          ? const Value.absent()
          : Value(lastStatusJson),
      lastSeenMs: lastSeenMs == null && nullToAbsent
          ? const Value.absent()
          : Value(lastSeenMs),
      lastSyncedMs: lastSyncedMs == null && nullToAbsent
          ? const Value.absent()
          : Value(lastSyncedMs),
    );
  }

  factory DeviceStateRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DeviceStateRow(
      deviceId: serializer.fromJson<String>(json['deviceId']),
      epoch: serializer.fromJson<int>(json['epoch']),
      lastAckedSeq: serializer.fromJson<int>(json['lastAckedSeq']),
      bondParticipant: serializer.fromJson<String?>(json['bondParticipant']),
      lastStatusJson: serializer.fromJson<String?>(json['lastStatusJson']),
      lastSeenMs: serializer.fromJson<int?>(json['lastSeenMs']),
      lastSyncedMs: serializer.fromJson<int?>(json['lastSyncedMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'deviceId': serializer.toJson<String>(deviceId),
      'epoch': serializer.toJson<int>(epoch),
      'lastAckedSeq': serializer.toJson<int>(lastAckedSeq),
      'bondParticipant': serializer.toJson<String?>(bondParticipant),
      'lastStatusJson': serializer.toJson<String?>(lastStatusJson),
      'lastSeenMs': serializer.toJson<int?>(lastSeenMs),
      'lastSyncedMs': serializer.toJson<int?>(lastSyncedMs),
    };
  }

  DeviceStateRow copyWith({
    String? deviceId,
    int? epoch,
    int? lastAckedSeq,
    Value<String?> bondParticipant = const Value.absent(),
    Value<String?> lastStatusJson = const Value.absent(),
    Value<int?> lastSeenMs = const Value.absent(),
    Value<int?> lastSyncedMs = const Value.absent(),
  }) => DeviceStateRow(
    deviceId: deviceId ?? this.deviceId,
    epoch: epoch ?? this.epoch,
    lastAckedSeq: lastAckedSeq ?? this.lastAckedSeq,
    bondParticipant: bondParticipant.present
        ? bondParticipant.value
        : this.bondParticipant,
    lastStatusJson: lastStatusJson.present
        ? lastStatusJson.value
        : this.lastStatusJson,
    lastSeenMs: lastSeenMs.present ? lastSeenMs.value : this.lastSeenMs,
    lastSyncedMs: lastSyncedMs.present ? lastSyncedMs.value : this.lastSyncedMs,
  );
  DeviceStateRow copyWithCompanion(DeviceStatesCompanion data) {
    return DeviceStateRow(
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      epoch: data.epoch.present ? data.epoch.value : this.epoch,
      lastAckedSeq: data.lastAckedSeq.present
          ? data.lastAckedSeq.value
          : this.lastAckedSeq,
      bondParticipant: data.bondParticipant.present
          ? data.bondParticipant.value
          : this.bondParticipant,
      lastStatusJson: data.lastStatusJson.present
          ? data.lastStatusJson.value
          : this.lastStatusJson,
      lastSeenMs: data.lastSeenMs.present
          ? data.lastSeenMs.value
          : this.lastSeenMs,
      lastSyncedMs: data.lastSyncedMs.present
          ? data.lastSyncedMs.value
          : this.lastSyncedMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DeviceStateRow(')
          ..write('deviceId: $deviceId, ')
          ..write('epoch: $epoch, ')
          ..write('lastAckedSeq: $lastAckedSeq, ')
          ..write('bondParticipant: $bondParticipant, ')
          ..write('lastStatusJson: $lastStatusJson, ')
          ..write('lastSeenMs: $lastSeenMs, ')
          ..write('lastSyncedMs: $lastSyncedMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    deviceId,
    epoch,
    lastAckedSeq,
    bondParticipant,
    lastStatusJson,
    lastSeenMs,
    lastSyncedMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DeviceStateRow &&
          other.deviceId == this.deviceId &&
          other.epoch == this.epoch &&
          other.lastAckedSeq == this.lastAckedSeq &&
          other.bondParticipant == this.bondParticipant &&
          other.lastStatusJson == this.lastStatusJson &&
          other.lastSeenMs == this.lastSeenMs &&
          other.lastSyncedMs == this.lastSyncedMs);
}

class DeviceStatesCompanion extends UpdateCompanion<DeviceStateRow> {
  final Value<String> deviceId;
  final Value<int> epoch;
  final Value<int> lastAckedSeq;
  final Value<String?> bondParticipant;
  final Value<String?> lastStatusJson;
  final Value<int?> lastSeenMs;
  final Value<int?> lastSyncedMs;
  final Value<int> rowid;
  const DeviceStatesCompanion({
    this.deviceId = const Value.absent(),
    this.epoch = const Value.absent(),
    this.lastAckedSeq = const Value.absent(),
    this.bondParticipant = const Value.absent(),
    this.lastStatusJson = const Value.absent(),
    this.lastSeenMs = const Value.absent(),
    this.lastSyncedMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DeviceStatesCompanion.insert({
    required String deviceId,
    this.epoch = const Value.absent(),
    this.lastAckedSeq = const Value.absent(),
    this.bondParticipant = const Value.absent(),
    this.lastStatusJson = const Value.absent(),
    this.lastSeenMs = const Value.absent(),
    this.lastSyncedMs = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : deviceId = Value(deviceId);
  static Insertable<DeviceStateRow> custom({
    Expression<String>? deviceId,
    Expression<int>? epoch,
    Expression<int>? lastAckedSeq,
    Expression<String>? bondParticipant,
    Expression<String>? lastStatusJson,
    Expression<int>? lastSeenMs,
    Expression<int>? lastSyncedMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (deviceId != null) 'device_id': deviceId,
      if (epoch != null) 'epoch': epoch,
      if (lastAckedSeq != null) 'last_acked_seq': lastAckedSeq,
      if (bondParticipant != null) 'bond_participant': bondParticipant,
      if (lastStatusJson != null) 'last_status_json': lastStatusJson,
      if (lastSeenMs != null) 'last_seen_ms': lastSeenMs,
      if (lastSyncedMs != null) 'last_synced_ms': lastSyncedMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DeviceStatesCompanion copyWith({
    Value<String>? deviceId,
    Value<int>? epoch,
    Value<int>? lastAckedSeq,
    Value<String?>? bondParticipant,
    Value<String?>? lastStatusJson,
    Value<int?>? lastSeenMs,
    Value<int?>? lastSyncedMs,
    Value<int>? rowid,
  }) {
    return DeviceStatesCompanion(
      deviceId: deviceId ?? this.deviceId,
      epoch: epoch ?? this.epoch,
      lastAckedSeq: lastAckedSeq ?? this.lastAckedSeq,
      bondParticipant: bondParticipant ?? this.bondParticipant,
      lastStatusJson: lastStatusJson ?? this.lastStatusJson,
      lastSeenMs: lastSeenMs ?? this.lastSeenMs,
      lastSyncedMs: lastSyncedMs ?? this.lastSyncedMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (epoch.present) {
      map['epoch'] = Variable<int>(epoch.value);
    }
    if (lastAckedSeq.present) {
      map['last_acked_seq'] = Variable<int>(lastAckedSeq.value);
    }
    if (bondParticipant.present) {
      map['bond_participant'] = Variable<String>(bondParticipant.value);
    }
    if (lastStatusJson.present) {
      map['last_status_json'] = Variable<String>(lastStatusJson.value);
    }
    if (lastSeenMs.present) {
      map['last_seen_ms'] = Variable<int>(lastSeenMs.value);
    }
    if (lastSyncedMs.present) {
      map['last_synced_ms'] = Variable<int>(lastSyncedMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DeviceStatesCompanion(')
          ..write('deviceId: $deviceId, ')
          ..write('epoch: $epoch, ')
          ..write('lastAckedSeq: $lastAckedSeq, ')
          ..write('bondParticipant: $bondParticipant, ')
          ..write('lastStatusJson: $lastStatusJson, ')
          ..write('lastSeenMs: $lastSeenMs, ')
          ..write('lastSyncedMs: $lastSyncedMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SessionsTable extends Sessions
    with TableInfo<$SessionsTable, SessionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SessionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _momentEventIdMeta = const VerificationMeta(
    'momentEventId',
  );
  @override
  late final GeneratedColumn<String> momentEventId = GeneratedColumn<String>(
    'moment_event_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _startedAtMsMeta = const VerificationMeta(
    'startedAtMs',
  );
  @override
  late final GeneratedColumn<int> startedAtMs = GeneratedColumn<int>(
    'started_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endedAtMsMeta = const VerificationMeta(
    'endedAtMs',
  );
  @override
  late final GeneratedColumn<int> endedAtMs = GeneratedColumn<int>(
    'ended_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _plannedBreathsMeta = const VerificationMeta(
    'plannedBreaths',
  );
  @override
  late final GeneratedColumn<int> plannedBreaths = GeneratedColumn<int>(
    'planned_breaths',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _completedBreathsMeta = const VerificationMeta(
    'completedBreaths',
  );
  @override
  late final GeneratedColumn<int> completedBreaths = GeneratedColumn<int>(
    'completed_breaths',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endedEarlyMeta = const VerificationMeta(
    'endedEarly',
  );
  @override
  late final GeneratedColumn<bool> endedEarly = GeneratedColumn<bool>(
    'ended_early',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("ended_early" IN (0, 1))',
    ),
  );
  static const VerificationMeta _patternInSecMeta = const VerificationMeta(
    'patternInSec',
  );
  @override
  late final GeneratedColumn<int> patternInSec = GeneratedColumn<int>(
    'pattern_in_sec',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _patternOutSecMeta = const VerificationMeta(
    'patternOutSec',
  );
  @override
  late final GeneratedColumn<int> patternOutSec = GeneratedColumn<int>(
    'pattern_out_sec',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    sessionId,
    momentEventId,
    startedAtMs,
    endedAtMs,
    plannedBreaths,
    completedBreaths,
    endedEarly,
    patternInSec,
    patternOutSec,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sessions';
  @override
  VerificationContext validateIntegrity(
    Insertable<SessionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('moment_event_id')) {
      context.handle(
        _momentEventIdMeta,
        momentEventId.isAcceptableOrUnknown(
          data['moment_event_id']!,
          _momentEventIdMeta,
        ),
      );
    }
    if (data.containsKey('started_at_ms')) {
      context.handle(
        _startedAtMsMeta,
        startedAtMs.isAcceptableOrUnknown(
          data['started_at_ms']!,
          _startedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_startedAtMsMeta);
    }
    if (data.containsKey('ended_at_ms')) {
      context.handle(
        _endedAtMsMeta,
        endedAtMs.isAcceptableOrUnknown(data['ended_at_ms']!, _endedAtMsMeta),
      );
    } else if (isInserting) {
      context.missing(_endedAtMsMeta);
    }
    if (data.containsKey('planned_breaths')) {
      context.handle(
        _plannedBreathsMeta,
        plannedBreaths.isAcceptableOrUnknown(
          data['planned_breaths']!,
          _plannedBreathsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_plannedBreathsMeta);
    }
    if (data.containsKey('completed_breaths')) {
      context.handle(
        _completedBreathsMeta,
        completedBreaths.isAcceptableOrUnknown(
          data['completed_breaths']!,
          _completedBreathsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_completedBreathsMeta);
    }
    if (data.containsKey('ended_early')) {
      context.handle(
        _endedEarlyMeta,
        endedEarly.isAcceptableOrUnknown(data['ended_early']!, _endedEarlyMeta),
      );
    } else if (isInserting) {
      context.missing(_endedEarlyMeta);
    }
    if (data.containsKey('pattern_in_sec')) {
      context.handle(
        _patternInSecMeta,
        patternInSec.isAcceptableOrUnknown(
          data['pattern_in_sec']!,
          _patternInSecMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_patternInSecMeta);
    }
    if (data.containsKey('pattern_out_sec')) {
      context.handle(
        _patternOutSecMeta,
        patternOutSec.isAcceptableOrUnknown(
          data['pattern_out_sec']!,
          _patternOutSecMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_patternOutSecMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {sessionId};
  @override
  SessionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SessionRow(
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      momentEventId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}moment_event_id'],
      ),
      startedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}started_at_ms'],
      )!,
      endedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ended_at_ms'],
      )!,
      plannedBreaths: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}planned_breaths'],
      )!,
      completedBreaths: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}completed_breaths'],
      )!,
      endedEarly: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}ended_early'],
      )!,
      patternInSec: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pattern_in_sec'],
      )!,
      patternOutSec: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pattern_out_sec'],
      )!,
    );
  }

  @override
  $SessionsTable createAlias(String alias) {
    return $SessionsTable(attachedDatabase, alias);
  }
}

class SessionRow extends DataClass implements Insertable<SessionRow> {
  final String sessionId;
  final String? momentEventId;
  final int startedAtMs;
  final int endedAtMs;
  final int plannedBreaths;
  final int completedBreaths;
  final bool endedEarly;
  final int patternInSec;
  final int patternOutSec;
  const SessionRow({
    required this.sessionId,
    this.momentEventId,
    required this.startedAtMs,
    required this.endedAtMs,
    required this.plannedBreaths,
    required this.completedBreaths,
    required this.endedEarly,
    required this.patternInSec,
    required this.patternOutSec,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['session_id'] = Variable<String>(sessionId);
    if (!nullToAbsent || momentEventId != null) {
      map['moment_event_id'] = Variable<String>(momentEventId);
    }
    map['started_at_ms'] = Variable<int>(startedAtMs);
    map['ended_at_ms'] = Variable<int>(endedAtMs);
    map['planned_breaths'] = Variable<int>(plannedBreaths);
    map['completed_breaths'] = Variable<int>(completedBreaths);
    map['ended_early'] = Variable<bool>(endedEarly);
    map['pattern_in_sec'] = Variable<int>(patternInSec);
    map['pattern_out_sec'] = Variable<int>(patternOutSec);
    return map;
  }

  SessionsCompanion toCompanion(bool nullToAbsent) {
    return SessionsCompanion(
      sessionId: Value(sessionId),
      momentEventId: momentEventId == null && nullToAbsent
          ? const Value.absent()
          : Value(momentEventId),
      startedAtMs: Value(startedAtMs),
      endedAtMs: Value(endedAtMs),
      plannedBreaths: Value(plannedBreaths),
      completedBreaths: Value(completedBreaths),
      endedEarly: Value(endedEarly),
      patternInSec: Value(patternInSec),
      patternOutSec: Value(patternOutSec),
    );
  }

  factory SessionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SessionRow(
      sessionId: serializer.fromJson<String>(json['sessionId']),
      momentEventId: serializer.fromJson<String?>(json['momentEventId']),
      startedAtMs: serializer.fromJson<int>(json['startedAtMs']),
      endedAtMs: serializer.fromJson<int>(json['endedAtMs']),
      plannedBreaths: serializer.fromJson<int>(json['plannedBreaths']),
      completedBreaths: serializer.fromJson<int>(json['completedBreaths']),
      endedEarly: serializer.fromJson<bool>(json['endedEarly']),
      patternInSec: serializer.fromJson<int>(json['patternInSec']),
      patternOutSec: serializer.fromJson<int>(json['patternOutSec']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'sessionId': serializer.toJson<String>(sessionId),
      'momentEventId': serializer.toJson<String?>(momentEventId),
      'startedAtMs': serializer.toJson<int>(startedAtMs),
      'endedAtMs': serializer.toJson<int>(endedAtMs),
      'plannedBreaths': serializer.toJson<int>(plannedBreaths),
      'completedBreaths': serializer.toJson<int>(completedBreaths),
      'endedEarly': serializer.toJson<bool>(endedEarly),
      'patternInSec': serializer.toJson<int>(patternInSec),
      'patternOutSec': serializer.toJson<int>(patternOutSec),
    };
  }

  SessionRow copyWith({
    String? sessionId,
    Value<String?> momentEventId = const Value.absent(),
    int? startedAtMs,
    int? endedAtMs,
    int? plannedBreaths,
    int? completedBreaths,
    bool? endedEarly,
    int? patternInSec,
    int? patternOutSec,
  }) => SessionRow(
    sessionId: sessionId ?? this.sessionId,
    momentEventId: momentEventId.present
        ? momentEventId.value
        : this.momentEventId,
    startedAtMs: startedAtMs ?? this.startedAtMs,
    endedAtMs: endedAtMs ?? this.endedAtMs,
    plannedBreaths: plannedBreaths ?? this.plannedBreaths,
    completedBreaths: completedBreaths ?? this.completedBreaths,
    endedEarly: endedEarly ?? this.endedEarly,
    patternInSec: patternInSec ?? this.patternInSec,
    patternOutSec: patternOutSec ?? this.patternOutSec,
  );
  SessionRow copyWithCompanion(SessionsCompanion data) {
    return SessionRow(
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      momentEventId: data.momentEventId.present
          ? data.momentEventId.value
          : this.momentEventId,
      startedAtMs: data.startedAtMs.present
          ? data.startedAtMs.value
          : this.startedAtMs,
      endedAtMs: data.endedAtMs.present ? data.endedAtMs.value : this.endedAtMs,
      plannedBreaths: data.plannedBreaths.present
          ? data.plannedBreaths.value
          : this.plannedBreaths,
      completedBreaths: data.completedBreaths.present
          ? data.completedBreaths.value
          : this.completedBreaths,
      endedEarly: data.endedEarly.present
          ? data.endedEarly.value
          : this.endedEarly,
      patternInSec: data.patternInSec.present
          ? data.patternInSec.value
          : this.patternInSec,
      patternOutSec: data.patternOutSec.present
          ? data.patternOutSec.value
          : this.patternOutSec,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SessionRow(')
          ..write('sessionId: $sessionId, ')
          ..write('momentEventId: $momentEventId, ')
          ..write('startedAtMs: $startedAtMs, ')
          ..write('endedAtMs: $endedAtMs, ')
          ..write('plannedBreaths: $plannedBreaths, ')
          ..write('completedBreaths: $completedBreaths, ')
          ..write('endedEarly: $endedEarly, ')
          ..write('patternInSec: $patternInSec, ')
          ..write('patternOutSec: $patternOutSec')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    sessionId,
    momentEventId,
    startedAtMs,
    endedAtMs,
    plannedBreaths,
    completedBreaths,
    endedEarly,
    patternInSec,
    patternOutSec,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SessionRow &&
          other.sessionId == this.sessionId &&
          other.momentEventId == this.momentEventId &&
          other.startedAtMs == this.startedAtMs &&
          other.endedAtMs == this.endedAtMs &&
          other.plannedBreaths == this.plannedBreaths &&
          other.completedBreaths == this.completedBreaths &&
          other.endedEarly == this.endedEarly &&
          other.patternInSec == this.patternInSec &&
          other.patternOutSec == this.patternOutSec);
}

class SessionsCompanion extends UpdateCompanion<SessionRow> {
  final Value<String> sessionId;
  final Value<String?> momentEventId;
  final Value<int> startedAtMs;
  final Value<int> endedAtMs;
  final Value<int> plannedBreaths;
  final Value<int> completedBreaths;
  final Value<bool> endedEarly;
  final Value<int> patternInSec;
  final Value<int> patternOutSec;
  final Value<int> rowid;
  const SessionsCompanion({
    this.sessionId = const Value.absent(),
    this.momentEventId = const Value.absent(),
    this.startedAtMs = const Value.absent(),
    this.endedAtMs = const Value.absent(),
    this.plannedBreaths = const Value.absent(),
    this.completedBreaths = const Value.absent(),
    this.endedEarly = const Value.absent(),
    this.patternInSec = const Value.absent(),
    this.patternOutSec = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SessionsCompanion.insert({
    required String sessionId,
    this.momentEventId = const Value.absent(),
    required int startedAtMs,
    required int endedAtMs,
    required int plannedBreaths,
    required int completedBreaths,
    required bool endedEarly,
    required int patternInSec,
    required int patternOutSec,
    this.rowid = const Value.absent(),
  }) : sessionId = Value(sessionId),
       startedAtMs = Value(startedAtMs),
       endedAtMs = Value(endedAtMs),
       plannedBreaths = Value(plannedBreaths),
       completedBreaths = Value(completedBreaths),
       endedEarly = Value(endedEarly),
       patternInSec = Value(patternInSec),
       patternOutSec = Value(patternOutSec);
  static Insertable<SessionRow> custom({
    Expression<String>? sessionId,
    Expression<String>? momentEventId,
    Expression<int>? startedAtMs,
    Expression<int>? endedAtMs,
    Expression<int>? plannedBreaths,
    Expression<int>? completedBreaths,
    Expression<bool>? endedEarly,
    Expression<int>? patternInSec,
    Expression<int>? patternOutSec,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (sessionId != null) 'session_id': sessionId,
      if (momentEventId != null) 'moment_event_id': momentEventId,
      if (startedAtMs != null) 'started_at_ms': startedAtMs,
      if (endedAtMs != null) 'ended_at_ms': endedAtMs,
      if (plannedBreaths != null) 'planned_breaths': plannedBreaths,
      if (completedBreaths != null) 'completed_breaths': completedBreaths,
      if (endedEarly != null) 'ended_early': endedEarly,
      if (patternInSec != null) 'pattern_in_sec': patternInSec,
      if (patternOutSec != null) 'pattern_out_sec': patternOutSec,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SessionsCompanion copyWith({
    Value<String>? sessionId,
    Value<String?>? momentEventId,
    Value<int>? startedAtMs,
    Value<int>? endedAtMs,
    Value<int>? plannedBreaths,
    Value<int>? completedBreaths,
    Value<bool>? endedEarly,
    Value<int>? patternInSec,
    Value<int>? patternOutSec,
    Value<int>? rowid,
  }) {
    return SessionsCompanion(
      sessionId: sessionId ?? this.sessionId,
      momentEventId: momentEventId ?? this.momentEventId,
      startedAtMs: startedAtMs ?? this.startedAtMs,
      endedAtMs: endedAtMs ?? this.endedAtMs,
      plannedBreaths: plannedBreaths ?? this.plannedBreaths,
      completedBreaths: completedBreaths ?? this.completedBreaths,
      endedEarly: endedEarly ?? this.endedEarly,
      patternInSec: patternInSec ?? this.patternInSec,
      patternOutSec: patternOutSec ?? this.patternOutSec,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (momentEventId.present) {
      map['moment_event_id'] = Variable<String>(momentEventId.value);
    }
    if (startedAtMs.present) {
      map['started_at_ms'] = Variable<int>(startedAtMs.value);
    }
    if (endedAtMs.present) {
      map['ended_at_ms'] = Variable<int>(endedAtMs.value);
    }
    if (plannedBreaths.present) {
      map['planned_breaths'] = Variable<int>(plannedBreaths.value);
    }
    if (completedBreaths.present) {
      map['completed_breaths'] = Variable<int>(completedBreaths.value);
    }
    if (endedEarly.present) {
      map['ended_early'] = Variable<bool>(endedEarly.value);
    }
    if (patternInSec.present) {
      map['pattern_in_sec'] = Variable<int>(patternInSec.value);
    }
    if (patternOutSec.present) {
      map['pattern_out_sec'] = Variable<int>(patternOutSec.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SessionsCompanion(')
          ..write('sessionId: $sessionId, ')
          ..write('momentEventId: $momentEventId, ')
          ..write('startedAtMs: $startedAtMs, ')
          ..write('endedAtMs: $endedAtMs, ')
          ..write('plannedBreaths: $plannedBreaths, ')
          ..write('completedBreaths: $completedBreaths, ')
          ..write('endedEarly: $endedEarly, ')
          ..write('patternInSec: $patternInSec, ')
          ..write('patternOutSec: $patternOutSec, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CheckinsTable extends Checkins
    with TableInfo<$CheckinsTable, CheckinRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CheckinsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _checkinIdMeta = const VerificationMeta(
    'checkinId',
  );
  @override
  late final GeneratedColumn<String> checkinId = GeneratedColumn<String>(
    'checkin_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _answerMeta = const VerificationMeta('answer');
  @override
  late final GeneratedColumn<String> answer = GeneratedColumn<String>(
    'answer',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _atMsMeta = const VerificationMeta('atMs');
  @override
  late final GeneratedColumn<int> atMs = GeneratedColumn<int>(
    'at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [checkinId, sessionId, answer, atMs];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'checkins';
  @override
  VerificationContext validateIntegrity(
    Insertable<CheckinRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('checkin_id')) {
      context.handle(
        _checkinIdMeta,
        checkinId.isAcceptableOrUnknown(data['checkin_id']!, _checkinIdMeta),
      );
    } else if (isInserting) {
      context.missing(_checkinIdMeta);
    }
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    }
    if (data.containsKey('answer')) {
      context.handle(
        _answerMeta,
        answer.isAcceptableOrUnknown(data['answer']!, _answerMeta),
      );
    } else if (isInserting) {
      context.missing(_answerMeta);
    }
    if (data.containsKey('at_ms')) {
      context.handle(
        _atMsMeta,
        atMs.isAcceptableOrUnknown(data['at_ms']!, _atMsMeta),
      );
    } else if (isInserting) {
      context.missing(_atMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {checkinId};
  @override
  CheckinRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CheckinRow(
      checkinId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}checkin_id'],
      )!,
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      ),
      answer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}answer'],
      )!,
      atMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}at_ms'],
      )!,
    );
  }

  @override
  $CheckinsTable createAlias(String alias) {
    return $CheckinsTable(attachedDatabase, alias);
  }
}

class CheckinRow extends DataClass implements Insertable<CheckinRow> {
  final String checkinId;
  final String? sessionId;

  /// better | same | worse | skipped
  final String answer;
  final int atMs;
  const CheckinRow({
    required this.checkinId,
    this.sessionId,
    required this.answer,
    required this.atMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['checkin_id'] = Variable<String>(checkinId);
    if (!nullToAbsent || sessionId != null) {
      map['session_id'] = Variable<String>(sessionId);
    }
    map['answer'] = Variable<String>(answer);
    map['at_ms'] = Variable<int>(atMs);
    return map;
  }

  CheckinsCompanion toCompanion(bool nullToAbsent) {
    return CheckinsCompanion(
      checkinId: Value(checkinId),
      sessionId: sessionId == null && nullToAbsent
          ? const Value.absent()
          : Value(sessionId),
      answer: Value(answer),
      atMs: Value(atMs),
    );
  }

  factory CheckinRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CheckinRow(
      checkinId: serializer.fromJson<String>(json['checkinId']),
      sessionId: serializer.fromJson<String?>(json['sessionId']),
      answer: serializer.fromJson<String>(json['answer']),
      atMs: serializer.fromJson<int>(json['atMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'checkinId': serializer.toJson<String>(checkinId),
      'sessionId': serializer.toJson<String?>(sessionId),
      'answer': serializer.toJson<String>(answer),
      'atMs': serializer.toJson<int>(atMs),
    };
  }

  CheckinRow copyWith({
    String? checkinId,
    Value<String?> sessionId = const Value.absent(),
    String? answer,
    int? atMs,
  }) => CheckinRow(
    checkinId: checkinId ?? this.checkinId,
    sessionId: sessionId.present ? sessionId.value : this.sessionId,
    answer: answer ?? this.answer,
    atMs: atMs ?? this.atMs,
  );
  CheckinRow copyWithCompanion(CheckinsCompanion data) {
    return CheckinRow(
      checkinId: data.checkinId.present ? data.checkinId.value : this.checkinId,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      answer: data.answer.present ? data.answer.value : this.answer,
      atMs: data.atMs.present ? data.atMs.value : this.atMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CheckinRow(')
          ..write('checkinId: $checkinId, ')
          ..write('sessionId: $sessionId, ')
          ..write('answer: $answer, ')
          ..write('atMs: $atMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(checkinId, sessionId, answer, atMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CheckinRow &&
          other.checkinId == this.checkinId &&
          other.sessionId == this.sessionId &&
          other.answer == this.answer &&
          other.atMs == this.atMs);
}

class CheckinsCompanion extends UpdateCompanion<CheckinRow> {
  final Value<String> checkinId;
  final Value<String?> sessionId;
  final Value<String> answer;
  final Value<int> atMs;
  final Value<int> rowid;
  const CheckinsCompanion({
    this.checkinId = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.answer = const Value.absent(),
    this.atMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CheckinsCompanion.insert({
    required String checkinId,
    this.sessionId = const Value.absent(),
    required String answer,
    required int atMs,
    this.rowid = const Value.absent(),
  }) : checkinId = Value(checkinId),
       answer = Value(answer),
       atMs = Value(atMs);
  static Insertable<CheckinRow> custom({
    Expression<String>? checkinId,
    Expression<String>? sessionId,
    Expression<String>? answer,
    Expression<int>? atMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (checkinId != null) 'checkin_id': checkinId,
      if (sessionId != null) 'session_id': sessionId,
      if (answer != null) 'answer': answer,
      if (atMs != null) 'at_ms': atMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CheckinsCompanion copyWith({
    Value<String>? checkinId,
    Value<String?>? sessionId,
    Value<String>? answer,
    Value<int>? atMs,
    Value<int>? rowid,
  }) {
    return CheckinsCompanion(
      checkinId: checkinId ?? this.checkinId,
      sessionId: sessionId ?? this.sessionId,
      answer: answer ?? this.answer,
      atMs: atMs ?? this.atMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (checkinId.present) {
      map['checkin_id'] = Variable<String>(checkinId.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (answer.present) {
      map['answer'] = Variable<String>(answer.value);
    }
    if (atMs.present) {
      map['at_ms'] = Variable<int>(atMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CheckinsCompanion(')
          ..write('checkinId: $checkinId, ')
          ..write('sessionId: $sessionId, ')
          ..write('answer: $answer, ')
          ..write('atMs: $atMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ConsentsTable extends Consents
    with TableInfo<$ConsentsTable, ConsentRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ConsentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _purposeMeta = const VerificationMeta(
    'purpose',
  );
  @override
  late final GeneratedColumn<String> purpose = GeneratedColumn<String>(
    'purpose',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<String> version = GeneratedColumn<String>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _grantedMeta = const VerificationMeta(
    'granted',
  );
  @override
  late final GeneratedColumn<bool> granted = GeneratedColumn<bool>(
    'granted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("granted" IN (0, 1))',
    ),
  );
  static const VerificationMeta _atMsMeta = const VerificationMeta('atMs');
  @override
  late final GeneratedColumn<int> atMs = GeneratedColumn<int>(
    'at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, purpose, version, granted, atMs];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'consents';
  @override
  VerificationContext validateIntegrity(
    Insertable<ConsentRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('purpose')) {
      context.handle(
        _purposeMeta,
        purpose.isAcceptableOrUnknown(data['purpose']!, _purposeMeta),
      );
    } else if (isInserting) {
      context.missing(_purposeMeta);
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    } else if (isInserting) {
      context.missing(_versionMeta);
    }
    if (data.containsKey('granted')) {
      context.handle(
        _grantedMeta,
        granted.isAcceptableOrUnknown(data['granted']!, _grantedMeta),
      );
    } else if (isInserting) {
      context.missing(_grantedMeta);
    }
    if (data.containsKey('at_ms')) {
      context.handle(
        _atMsMeta,
        atMs.isAcceptableOrUnknown(data['at_ms']!, _atMsMeta),
      );
    } else if (isInserting) {
      context.missing(_atMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ConsentRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ConsentRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      purpose: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}purpose'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}version'],
      )!,
      granted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}granted'],
      )!,
      atMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}at_ms'],
      )!,
    );
  }

  @override
  $ConsentsTable createAlias(String alias) {
    return $ConsentsTable(attachedDatabase, alias);
  }
}

class ConsentRow extends DataClass implements Insertable<ConsentRow> {
  final int id;

  /// app | research
  final String purpose;
  final String version;
  final bool granted;
  final int atMs;
  const ConsentRow({
    required this.id,
    required this.purpose,
    required this.version,
    required this.granted,
    required this.atMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['purpose'] = Variable<String>(purpose);
    map['version'] = Variable<String>(version);
    map['granted'] = Variable<bool>(granted);
    map['at_ms'] = Variable<int>(atMs);
    return map;
  }

  ConsentsCompanion toCompanion(bool nullToAbsent) {
    return ConsentsCompanion(
      id: Value(id),
      purpose: Value(purpose),
      version: Value(version),
      granted: Value(granted),
      atMs: Value(atMs),
    );
  }

  factory ConsentRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ConsentRow(
      id: serializer.fromJson<int>(json['id']),
      purpose: serializer.fromJson<String>(json['purpose']),
      version: serializer.fromJson<String>(json['version']),
      granted: serializer.fromJson<bool>(json['granted']),
      atMs: serializer.fromJson<int>(json['atMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'purpose': serializer.toJson<String>(purpose),
      'version': serializer.toJson<String>(version),
      'granted': serializer.toJson<bool>(granted),
      'atMs': serializer.toJson<int>(atMs),
    };
  }

  ConsentRow copyWith({
    int? id,
    String? purpose,
    String? version,
    bool? granted,
    int? atMs,
  }) => ConsentRow(
    id: id ?? this.id,
    purpose: purpose ?? this.purpose,
    version: version ?? this.version,
    granted: granted ?? this.granted,
    atMs: atMs ?? this.atMs,
  );
  ConsentRow copyWithCompanion(ConsentsCompanion data) {
    return ConsentRow(
      id: data.id.present ? data.id.value : this.id,
      purpose: data.purpose.present ? data.purpose.value : this.purpose,
      version: data.version.present ? data.version.value : this.version,
      granted: data.granted.present ? data.granted.value : this.granted,
      atMs: data.atMs.present ? data.atMs.value : this.atMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ConsentRow(')
          ..write('id: $id, ')
          ..write('purpose: $purpose, ')
          ..write('version: $version, ')
          ..write('granted: $granted, ')
          ..write('atMs: $atMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, purpose, version, granted, atMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ConsentRow &&
          other.id == this.id &&
          other.purpose == this.purpose &&
          other.version == this.version &&
          other.granted == this.granted &&
          other.atMs == this.atMs);
}

class ConsentsCompanion extends UpdateCompanion<ConsentRow> {
  final Value<int> id;
  final Value<String> purpose;
  final Value<String> version;
  final Value<bool> granted;
  final Value<int> atMs;
  const ConsentsCompanion({
    this.id = const Value.absent(),
    this.purpose = const Value.absent(),
    this.version = const Value.absent(),
    this.granted = const Value.absent(),
    this.atMs = const Value.absent(),
  });
  ConsentsCompanion.insert({
    this.id = const Value.absent(),
    required String purpose,
    required String version,
    required bool granted,
    required int atMs,
  }) : purpose = Value(purpose),
       version = Value(version),
       granted = Value(granted),
       atMs = Value(atMs);
  static Insertable<ConsentRow> custom({
    Expression<int>? id,
    Expression<String>? purpose,
    Expression<String>? version,
    Expression<bool>? granted,
    Expression<int>? atMs,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (purpose != null) 'purpose': purpose,
      if (version != null) 'version': version,
      if (granted != null) 'granted': granted,
      if (atMs != null) 'at_ms': atMs,
    });
  }

  ConsentsCompanion copyWith({
    Value<int>? id,
    Value<String>? purpose,
    Value<String>? version,
    Value<bool>? granted,
    Value<int>? atMs,
  }) {
    return ConsentsCompanion(
      id: id ?? this.id,
      purpose: purpose ?? this.purpose,
      version: version ?? this.version,
      granted: granted ?? this.granted,
      atMs: atMs ?? this.atMs,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (purpose.present) {
      map['purpose'] = Variable<String>(purpose.value);
    }
    if (version.present) {
      map['version'] = Variable<String>(version.value);
    }
    if (granted.present) {
      map['granted'] = Variable<bool>(granted.value);
    }
    if (atMs.present) {
      map['at_ms'] = Variable<int>(atMs.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ConsentsCompanion(')
          ..write('id: $id, ')
          ..write('purpose: $purpose, ')
          ..write('version: $version, ')
          ..write('granted: $granted, ')
          ..write('atMs: $atMs')
          ..write(')'))
        .toString();
  }
}

class $OutboxTable extends Outbox with TableInfo<$OutboxTable, OutboxRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OutboxTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _refMeta = const VerificationMeta('ref');
  @override
  late final GeneratedColumn<String> ref = GeneratedColumn<String>(
    'ref',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMsMeta = const VerificationMeta(
    'createdAtMs',
  );
  @override
  late final GeneratedColumn<int> createdAtMs = GeneratedColumn<int>(
    'created_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _attemptsMeta = const VerificationMeta(
    'attempts',
  );
  @override
  late final GeneratedColumn<int> attempts = GeneratedColumn<int>(
    'attempts',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _nextTryAtMsMeta = const VerificationMeta(
    'nextTryAtMs',
  );
  @override
  late final GeneratedColumn<int> nextTryAtMs = GeneratedColumn<int>(
    'next_try_at_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sentAtMsMeta = const VerificationMeta(
    'sentAtMs',
  );
  @override
  late final GeneratedColumn<int> sentAtMs = GeneratedColumn<int>(
    'sent_at_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastErrorMeta = const VerificationMeta(
    'lastError',
  );
  @override
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
    'last_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    kind,
    ref,
    createdAtMs,
    attempts,
    nextTryAtMs,
    sentAtMs,
    lastError,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'outbox';
  @override
  VerificationContext validateIntegrity(
    Insertable<OutboxRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('ref')) {
      context.handle(
        _refMeta,
        ref.isAcceptableOrUnknown(data['ref']!, _refMeta),
      );
    } else if (isInserting) {
      context.missing(_refMeta);
    }
    if (data.containsKey('created_at_ms')) {
      context.handle(
        _createdAtMsMeta,
        createdAtMs.isAcceptableOrUnknown(
          data['created_at_ms']!,
          _createdAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtMsMeta);
    }
    if (data.containsKey('attempts')) {
      context.handle(
        _attemptsMeta,
        attempts.isAcceptableOrUnknown(data['attempts']!, _attemptsMeta),
      );
    }
    if (data.containsKey('next_try_at_ms')) {
      context.handle(
        _nextTryAtMsMeta,
        nextTryAtMs.isAcceptableOrUnknown(
          data['next_try_at_ms']!,
          _nextTryAtMsMeta,
        ),
      );
    }
    if (data.containsKey('sent_at_ms')) {
      context.handle(
        _sentAtMsMeta,
        sentAtMs.isAcceptableOrUnknown(data['sent_at_ms']!, _sentAtMsMeta),
      );
    }
    if (data.containsKey('last_error')) {
      context.handle(
        _lastErrorMeta,
        lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  OutboxRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OutboxRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      ref: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ref'],
      )!,
      createdAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_ms'],
      )!,
      attempts: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}attempts'],
      )!,
      nextTryAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}next_try_at_ms'],
      ),
      sentAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sent_at_ms'],
      ),
      lastError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error'],
      ),
    );
  }

  @override
  $OutboxTable createAlias(String alias) {
    return $OutboxTable(attachedDatabase, alias);
  }
}

class OutboxRow extends DataClass implements Insertable<OutboxRow> {
  final int id;

  /// event | session | checkin | consent
  final String kind;

  /// Primary key of the referenced row (event_id, session_id, checkin_id, consent id).
  final String ref;
  final int createdAtMs;
  final int attempts;
  final int? nextTryAtMs;
  final int? sentAtMs;
  final String? lastError;
  const OutboxRow({
    required this.id,
    required this.kind,
    required this.ref,
    required this.createdAtMs,
    required this.attempts,
    this.nextTryAtMs,
    this.sentAtMs,
    this.lastError,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['kind'] = Variable<String>(kind);
    map['ref'] = Variable<String>(ref);
    map['created_at_ms'] = Variable<int>(createdAtMs);
    map['attempts'] = Variable<int>(attempts);
    if (!nullToAbsent || nextTryAtMs != null) {
      map['next_try_at_ms'] = Variable<int>(nextTryAtMs);
    }
    if (!nullToAbsent || sentAtMs != null) {
      map['sent_at_ms'] = Variable<int>(sentAtMs);
    }
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    return map;
  }

  OutboxCompanion toCompanion(bool nullToAbsent) {
    return OutboxCompanion(
      id: Value(id),
      kind: Value(kind),
      ref: Value(ref),
      createdAtMs: Value(createdAtMs),
      attempts: Value(attempts),
      nextTryAtMs: nextTryAtMs == null && nullToAbsent
          ? const Value.absent()
          : Value(nextTryAtMs),
      sentAtMs: sentAtMs == null && nullToAbsent
          ? const Value.absent()
          : Value(sentAtMs),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
    );
  }

  factory OutboxRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OutboxRow(
      id: serializer.fromJson<int>(json['id']),
      kind: serializer.fromJson<String>(json['kind']),
      ref: serializer.fromJson<String>(json['ref']),
      createdAtMs: serializer.fromJson<int>(json['createdAtMs']),
      attempts: serializer.fromJson<int>(json['attempts']),
      nextTryAtMs: serializer.fromJson<int?>(json['nextTryAtMs']),
      sentAtMs: serializer.fromJson<int?>(json['sentAtMs']),
      lastError: serializer.fromJson<String?>(json['lastError']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'kind': serializer.toJson<String>(kind),
      'ref': serializer.toJson<String>(ref),
      'createdAtMs': serializer.toJson<int>(createdAtMs),
      'attempts': serializer.toJson<int>(attempts),
      'nextTryAtMs': serializer.toJson<int?>(nextTryAtMs),
      'sentAtMs': serializer.toJson<int?>(sentAtMs),
      'lastError': serializer.toJson<String?>(lastError),
    };
  }

  OutboxRow copyWith({
    int? id,
    String? kind,
    String? ref,
    int? createdAtMs,
    int? attempts,
    Value<int?> nextTryAtMs = const Value.absent(),
    Value<int?> sentAtMs = const Value.absent(),
    Value<String?> lastError = const Value.absent(),
  }) => OutboxRow(
    id: id ?? this.id,
    kind: kind ?? this.kind,
    ref: ref ?? this.ref,
    createdAtMs: createdAtMs ?? this.createdAtMs,
    attempts: attempts ?? this.attempts,
    nextTryAtMs: nextTryAtMs.present ? nextTryAtMs.value : this.nextTryAtMs,
    sentAtMs: sentAtMs.present ? sentAtMs.value : this.sentAtMs,
    lastError: lastError.present ? lastError.value : this.lastError,
  );
  OutboxRow copyWithCompanion(OutboxCompanion data) {
    return OutboxRow(
      id: data.id.present ? data.id.value : this.id,
      kind: data.kind.present ? data.kind.value : this.kind,
      ref: data.ref.present ? data.ref.value : this.ref,
      createdAtMs: data.createdAtMs.present
          ? data.createdAtMs.value
          : this.createdAtMs,
      attempts: data.attempts.present ? data.attempts.value : this.attempts,
      nextTryAtMs: data.nextTryAtMs.present
          ? data.nextTryAtMs.value
          : this.nextTryAtMs,
      sentAtMs: data.sentAtMs.present ? data.sentAtMs.value : this.sentAtMs,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OutboxRow(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('ref: $ref, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('attempts: $attempts, ')
          ..write('nextTryAtMs: $nextTryAtMs, ')
          ..write('sentAtMs: $sentAtMs, ')
          ..write('lastError: $lastError')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    kind,
    ref,
    createdAtMs,
    attempts,
    nextTryAtMs,
    sentAtMs,
    lastError,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OutboxRow &&
          other.id == this.id &&
          other.kind == this.kind &&
          other.ref == this.ref &&
          other.createdAtMs == this.createdAtMs &&
          other.attempts == this.attempts &&
          other.nextTryAtMs == this.nextTryAtMs &&
          other.sentAtMs == this.sentAtMs &&
          other.lastError == this.lastError);
}

class OutboxCompanion extends UpdateCompanion<OutboxRow> {
  final Value<int> id;
  final Value<String> kind;
  final Value<String> ref;
  final Value<int> createdAtMs;
  final Value<int> attempts;
  final Value<int?> nextTryAtMs;
  final Value<int?> sentAtMs;
  final Value<String?> lastError;
  const OutboxCompanion({
    this.id = const Value.absent(),
    this.kind = const Value.absent(),
    this.ref = const Value.absent(),
    this.createdAtMs = const Value.absent(),
    this.attempts = const Value.absent(),
    this.nextTryAtMs = const Value.absent(),
    this.sentAtMs = const Value.absent(),
    this.lastError = const Value.absent(),
  });
  OutboxCompanion.insert({
    this.id = const Value.absent(),
    required String kind,
    required String ref,
    required int createdAtMs,
    this.attempts = const Value.absent(),
    this.nextTryAtMs = const Value.absent(),
    this.sentAtMs = const Value.absent(),
    this.lastError = const Value.absent(),
  }) : kind = Value(kind),
       ref = Value(ref),
       createdAtMs = Value(createdAtMs);
  static Insertable<OutboxRow> custom({
    Expression<int>? id,
    Expression<String>? kind,
    Expression<String>? ref,
    Expression<int>? createdAtMs,
    Expression<int>? attempts,
    Expression<int>? nextTryAtMs,
    Expression<int>? sentAtMs,
    Expression<String>? lastError,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kind != null) 'kind': kind,
      if (ref != null) 'ref': ref,
      if (createdAtMs != null) 'created_at_ms': createdAtMs,
      if (attempts != null) 'attempts': attempts,
      if (nextTryAtMs != null) 'next_try_at_ms': nextTryAtMs,
      if (sentAtMs != null) 'sent_at_ms': sentAtMs,
      if (lastError != null) 'last_error': lastError,
    });
  }

  OutboxCompanion copyWith({
    Value<int>? id,
    Value<String>? kind,
    Value<String>? ref,
    Value<int>? createdAtMs,
    Value<int>? attempts,
    Value<int?>? nextTryAtMs,
    Value<int?>? sentAtMs,
    Value<String?>? lastError,
  }) {
    return OutboxCompanion(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      ref: ref ?? this.ref,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      attempts: attempts ?? this.attempts,
      nextTryAtMs: nextTryAtMs ?? this.nextTryAtMs,
      sentAtMs: sentAtMs ?? this.sentAtMs,
      lastError: lastError ?? this.lastError,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (ref.present) {
      map['ref'] = Variable<String>(ref.value);
    }
    if (createdAtMs.present) {
      map['created_at_ms'] = Variable<int>(createdAtMs.value);
    }
    if (attempts.present) {
      map['attempts'] = Variable<int>(attempts.value);
    }
    if (nextTryAtMs.present) {
      map['next_try_at_ms'] = Variable<int>(nextTryAtMs.value);
    }
    if (sentAtMs.present) {
      map['sent_at_ms'] = Variable<int>(sentAtMs.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OutboxCompanion(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('ref: $ref, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('attempts: $attempts, ')
          ..write('nextTryAtMs: $nextTryAtMs, ')
          ..write('sentAtMs: $sentAtMs, ')
          ..write('lastError: $lastError')
          ..write(')'))
        .toString();
  }
}

class $SyncLogTable extends SyncLog with TableInfo<$SyncLogTable, SyncLogRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncLogTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _atMsMeta = const VerificationMeta('atMs');
  @override
  late final GeneratedColumn<int> atMs = GeneratedColumn<int>(
    'at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dirMeta = const VerificationMeta('dir');
  @override
  late final GeneratedColumn<String> dir = GeneratedColumn<String>(
    'dir',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, atMs, dir, body];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_log';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncLogRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('at_ms')) {
      context.handle(
        _atMsMeta,
        atMs.isAcceptableOrUnknown(data['at_ms']!, _atMsMeta),
      );
    } else if (isInserting) {
      context.missing(_atMsMeta);
    }
    if (data.containsKey('dir')) {
      context.handle(
        _dirMeta,
        dir.isAcceptableOrUnknown(data['dir']!, _dirMeta),
      );
    } else if (isInserting) {
      context.missing(_dirMeta);
    }
    if (data.containsKey('text')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['text']!, _bodyMeta),
      );
    } else if (isInserting) {
      context.missing(_bodyMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SyncLogRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncLogRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      atMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}at_ms'],
      )!,
      dir: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}dir'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}text'],
      )!,
    );
  }

  @override
  $SyncLogTable createAlias(String alias) {
    return $SyncLogTable(attachedDatabase, alias);
  }
}

class SyncLogRow extends DataClass implements Insertable<SyncLogRow> {
  final int id;
  final int atMs;

  /// sent | received | ok | warning | info
  final String dir;
  final String body;
  const SyncLogRow({
    required this.id,
    required this.atMs,
    required this.dir,
    required this.body,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['at_ms'] = Variable<int>(atMs);
    map['dir'] = Variable<String>(dir);
    map['text'] = Variable<String>(body);
    return map;
  }

  SyncLogCompanion toCompanion(bool nullToAbsent) {
    return SyncLogCompanion(
      id: Value(id),
      atMs: Value(atMs),
      dir: Value(dir),
      body: Value(body),
    );
  }

  factory SyncLogRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncLogRow(
      id: serializer.fromJson<int>(json['id']),
      atMs: serializer.fromJson<int>(json['atMs']),
      dir: serializer.fromJson<String>(json['dir']),
      body: serializer.fromJson<String>(json['body']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'atMs': serializer.toJson<int>(atMs),
      'dir': serializer.toJson<String>(dir),
      'body': serializer.toJson<String>(body),
    };
  }

  SyncLogRow copyWith({int? id, int? atMs, String? dir, String? body}) =>
      SyncLogRow(
        id: id ?? this.id,
        atMs: atMs ?? this.atMs,
        dir: dir ?? this.dir,
        body: body ?? this.body,
      );
  SyncLogRow copyWithCompanion(SyncLogCompanion data) {
    return SyncLogRow(
      id: data.id.present ? data.id.value : this.id,
      atMs: data.atMs.present ? data.atMs.value : this.atMs,
      dir: data.dir.present ? data.dir.value : this.dir,
      body: data.body.present ? data.body.value : this.body,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncLogRow(')
          ..write('id: $id, ')
          ..write('atMs: $atMs, ')
          ..write('dir: $dir, ')
          ..write('body: $body')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, atMs, dir, body);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncLogRow &&
          other.id == this.id &&
          other.atMs == this.atMs &&
          other.dir == this.dir &&
          other.body == this.body);
}

class SyncLogCompanion extends UpdateCompanion<SyncLogRow> {
  final Value<int> id;
  final Value<int> atMs;
  final Value<String> dir;
  final Value<String> body;
  const SyncLogCompanion({
    this.id = const Value.absent(),
    this.atMs = const Value.absent(),
    this.dir = const Value.absent(),
    this.body = const Value.absent(),
  });
  SyncLogCompanion.insert({
    this.id = const Value.absent(),
    required int atMs,
    required String dir,
    required String body,
  }) : atMs = Value(atMs),
       dir = Value(dir),
       body = Value(body);
  static Insertable<SyncLogRow> custom({
    Expression<int>? id,
    Expression<int>? atMs,
    Expression<String>? dir,
    Expression<String>? body,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (atMs != null) 'at_ms': atMs,
      if (dir != null) 'dir': dir,
      if (body != null) 'text': body,
    });
  }

  SyncLogCompanion copyWith({
    Value<int>? id,
    Value<int>? atMs,
    Value<String>? dir,
    Value<String>? body,
  }) {
    return SyncLogCompanion(
      id: id ?? this.id,
      atMs: atMs ?? this.atMs,
      dir: dir ?? this.dir,
      body: body ?? this.body,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (atMs.present) {
      map['at_ms'] = Variable<int>(atMs.value);
    }
    if (dir.present) {
      map['dir'] = Variable<String>(dir.value);
    }
    if (body.present) {
      map['text'] = Variable<String>(body.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncLogCompanion(')
          ..write('id: $id, ')
          ..write('atMs: $atMs, ')
          ..write('dir: $dir, ')
          ..write('body: $body')
          ..write(')'))
        .toString();
  }
}

class $SyncHistoryTable extends SyncHistory
    with TableInfo<$SyncHistoryTable, SyncHistoryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncHistoryTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _atMsMeta = const VerificationMeta('atMs');
  @override
  late final GeneratedColumn<int> atMs = GeneratedColumn<int>(
    'at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _countMeta = const VerificationMeta('count');
  @override
  late final GeneratedColumn<int> count = GeneratedColumn<int>(
    'count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, atMs, count];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_history';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncHistoryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('at_ms')) {
      context.handle(
        _atMsMeta,
        atMs.isAcceptableOrUnknown(data['at_ms']!, _atMsMeta),
      );
    } else if (isInserting) {
      context.missing(_atMsMeta);
    }
    if (data.containsKey('count')) {
      context.handle(
        _countMeta,
        count.isAcceptableOrUnknown(data['count']!, _countMeta),
      );
    } else if (isInserting) {
      context.missing(_countMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SyncHistoryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncHistoryRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      atMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}at_ms'],
      )!,
      count: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}count'],
      )!,
    );
  }

  @override
  $SyncHistoryTable createAlias(String alias) {
    return $SyncHistoryTable(attachedDatabase, alias);
  }
}

class SyncHistoryRow extends DataClass implements Insertable<SyncHistoryRow> {
  final int id;
  final int atMs;
  final int count;
  const SyncHistoryRow({
    required this.id,
    required this.atMs,
    required this.count,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['at_ms'] = Variable<int>(atMs);
    map['count'] = Variable<int>(count);
    return map;
  }

  SyncHistoryCompanion toCompanion(bool nullToAbsent) {
    return SyncHistoryCompanion(
      id: Value(id),
      atMs: Value(atMs),
      count: Value(count),
    );
  }

  factory SyncHistoryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncHistoryRow(
      id: serializer.fromJson<int>(json['id']),
      atMs: serializer.fromJson<int>(json['atMs']),
      count: serializer.fromJson<int>(json['count']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'atMs': serializer.toJson<int>(atMs),
      'count': serializer.toJson<int>(count),
    };
  }

  SyncHistoryRow copyWith({int? id, int? atMs, int? count}) => SyncHistoryRow(
    id: id ?? this.id,
    atMs: atMs ?? this.atMs,
    count: count ?? this.count,
  );
  SyncHistoryRow copyWithCompanion(SyncHistoryCompanion data) {
    return SyncHistoryRow(
      id: data.id.present ? data.id.value : this.id,
      atMs: data.atMs.present ? data.atMs.value : this.atMs,
      count: data.count.present ? data.count.value : this.count,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncHistoryRow(')
          ..write('id: $id, ')
          ..write('atMs: $atMs, ')
          ..write('count: $count')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, atMs, count);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncHistoryRow &&
          other.id == this.id &&
          other.atMs == this.atMs &&
          other.count == this.count);
}

class SyncHistoryCompanion extends UpdateCompanion<SyncHistoryRow> {
  final Value<int> id;
  final Value<int> atMs;
  final Value<int> count;
  const SyncHistoryCompanion({
    this.id = const Value.absent(),
    this.atMs = const Value.absent(),
    this.count = const Value.absent(),
  });
  SyncHistoryCompanion.insert({
    this.id = const Value.absent(),
    required int atMs,
    required int count,
  }) : atMs = Value(atMs),
       count = Value(count);
  static Insertable<SyncHistoryRow> custom({
    Expression<int>? id,
    Expression<int>? atMs,
    Expression<int>? count,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (atMs != null) 'at_ms': atMs,
      if (count != null) 'count': count,
    });
  }

  SyncHistoryCompanion copyWith({
    Value<int>? id,
    Value<int>? atMs,
    Value<int>? count,
  }) {
    return SyncHistoryCompanion(
      id: id ?? this.id,
      atMs: atMs ?? this.atMs,
      count: count ?? this.count,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (atMs.present) {
      map['at_ms'] = Variable<int>(atMs.value);
    }
    if (count.present) {
      map['count'] = Variable<int>(count.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncHistoryCompanion(')
          ..write('id: $id, ')
          ..write('atMs: $atMs, ')
          ..write('count: $count')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $EventsTable events = $EventsTable(this);
  late final $DeviceStatesTable deviceStates = $DeviceStatesTable(this);
  late final $SessionsTable sessions = $SessionsTable(this);
  late final $CheckinsTable checkins = $CheckinsTable(this);
  late final $ConsentsTable consents = $ConsentsTable(this);
  late final $OutboxTable outbox = $OutboxTable(this);
  late final $SyncLogTable syncLog = $SyncLogTable(this);
  late final $SyncHistoryTable syncHistory = $SyncHistoryTable(this);
  late final EventsDao eventsDao = EventsDao(this as AppDatabase);
  late final DeviceStateDao deviceStateDao = DeviceStateDao(
    this as AppDatabase,
  );
  late final OutboxDao outboxDao = OutboxDao(this as AppDatabase);
  late final SyncLogDao syncLogDao = SyncLogDao(this as AppDatabase);
  late final SyncHistoryDao syncHistoryDao = SyncHistoryDao(
    this as AppDatabase,
  );
  late final PauseDao pauseDao = PauseDao(this as AppDatabase);
  late final ConsentsDao consentsDao = ConsentsDao(this as AppDatabase);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    events,
    deviceStates,
    sessions,
    checkins,
    consents,
    outbox,
    syncLog,
    syncHistory,
  ];
}

typedef $$EventsTableCreateCompanionBuilder = EventsCompanion Function({
  required String eventId,
  required String deviceId,
  required int epoch,
  required int seq,
  Value<String> kind,
  required int deviceTimeMs,
  required int correctedTimeMs,
  required int receivedAtMs,
  Value<String> source,
  Value<String> handled,
  Value<int> rowid,
});
typedef $$EventsTableUpdateCompanionBuilder = EventsCompanion Function({
  Value<String> eventId,
  Value<String> deviceId,
  Value<int> epoch,
  Value<int> seq,
  Value<String> kind,
  Value<int> deviceTimeMs,
  Value<int> correctedTimeMs,
  Value<int> receivedAtMs,
  Value<String> source,
  Value<String> handled,
  Value<int> rowid,
});

class $$EventsTableFilterComposer
    extends Composer<_$AppDatabase, $EventsTable> {
  $$EventsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get eventId => $composableBuilder(
    column: $table.eventId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get epoch => $composableBuilder(
    column: $table.epoch,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get seq => $composableBuilder(
    column: $table.seq,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deviceTimeMs => $composableBuilder(
    column: $table.deviceTimeMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get correctedTimeMs => $composableBuilder(
    column: $table.correctedTimeMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get receivedAtMs => $composableBuilder(
    column: $table.receivedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get handled => $composableBuilder(
    column: $table.handled,
    builder: (column) => ColumnFilters(column),
  );
}

class $$EventsTableOrderingComposer
    extends Composer<_$AppDatabase, $EventsTable> {
  $$EventsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get eventId => $composableBuilder(
    column: $table.eventId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get epoch => $composableBuilder(
    column: $table.epoch,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get seq => $composableBuilder(
    column: $table.seq,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deviceTimeMs => $composableBuilder(
    column: $table.deviceTimeMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get correctedTimeMs => $composableBuilder(
    column: $table.correctedTimeMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get receivedAtMs => $composableBuilder(
    column: $table.receivedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get handled => $composableBuilder(
    column: $table.handled,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$EventsTableAnnotationComposer
    extends Composer<_$AppDatabase, $EventsTable> {
  $$EventsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get eventId =>
      $composableBuilder(column: $table.eventId, builder: (column) => column);

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<int> get epoch =>
      $composableBuilder(column: $table.epoch, builder: (column) => column);

  GeneratedColumn<int> get seq =>
      $composableBuilder(column: $table.seq, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get deviceTimeMs => $composableBuilder(
    column: $table.deviceTimeMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get correctedTimeMs => $composableBuilder(
    column: $table.correctedTimeMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get receivedAtMs => $composableBuilder(
    column: $table.receivedAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get handled =>
      $composableBuilder(column: $table.handled, builder: (column) => column);
}

class $$EventsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $EventsTable,
          EventRow,
          $$EventsTableFilterComposer,
          $$EventsTableOrderingComposer,
          $$EventsTableAnnotationComposer,
          $$EventsTableCreateCompanionBuilder,
          $$EventsTableUpdateCompanionBuilder,
          (EventRow, BaseReferences<_$AppDatabase, $EventsTable, EventRow>),
          EventRow,
          PrefetchHooks Function()
        > {
  $$EventsTableTableManager(_$AppDatabase db, $EventsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EventsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$EventsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$EventsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> eventId = const Value.absent(),
                Value<String> deviceId = const Value.absent(),
                Value<int> epoch = const Value.absent(),
                Value<int> seq = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<int> deviceTimeMs = const Value.absent(),
                Value<int> correctedTimeMs = const Value.absent(),
                Value<int> receivedAtMs = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String> handled = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EventsCompanion(
                eventId: eventId,
                deviceId: deviceId,
                epoch: epoch,
                seq: seq,
                kind: kind,
                deviceTimeMs: deviceTimeMs,
                correctedTimeMs: correctedTimeMs,
                receivedAtMs: receivedAtMs,
                source: source,
                handled: handled,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String eventId,
                required String deviceId,
                required int epoch,
                required int seq,
                Value<String> kind = const Value.absent(),
                required int deviceTimeMs,
                required int correctedTimeMs,
                required int receivedAtMs,
                Value<String> source = const Value.absent(),
                Value<String> handled = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EventsCompanion.insert(
                eventId: eventId,
                deviceId: deviceId,
                epoch: epoch,
                seq: seq,
                kind: kind,
                deviceTimeMs: deviceTimeMs,
                correctedTimeMs: correctedTimeMs,
                receivedAtMs: receivedAtMs,
                source: source,
                handled: handled,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$EventsTable, EventRow>(table),
                  BaseReferences<_$AppDatabase, $EventsTable, EventRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$EventsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $EventsTable,
      EventRow,
      $$EventsTableFilterComposer,
      $$EventsTableOrderingComposer,
      $$EventsTableAnnotationComposer,
      $$EventsTableCreateCompanionBuilder,
      $$EventsTableUpdateCompanionBuilder,
      (EventRow, BaseReferences<_$AppDatabase, $EventsTable, EventRow>),
      EventRow,
      PrefetchHooks Function()
    >;
typedef $$DeviceStatesTableCreateCompanionBuilder =
    DeviceStatesCompanion Function({
      required String deviceId,
      Value<int> epoch,
      Value<int> lastAckedSeq,
      Value<String?> bondParticipant,
      Value<String?> lastStatusJson,
      Value<int?> lastSeenMs,
      Value<int?> lastSyncedMs,
      Value<int> rowid,
    });
typedef $$DeviceStatesTableUpdateCompanionBuilder =
    DeviceStatesCompanion Function({
      Value<String> deviceId,
      Value<int> epoch,
      Value<int> lastAckedSeq,
      Value<String?> bondParticipant,
      Value<String?> lastStatusJson,
      Value<int?> lastSeenMs,
      Value<int?> lastSyncedMs,
      Value<int> rowid,
    });

class $$DeviceStatesTableFilterComposer
    extends Composer<_$AppDatabase, $DeviceStatesTable> {
  $$DeviceStatesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get epoch => $composableBuilder(
    column: $table.epoch,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastAckedSeq => $composableBuilder(
    column: $table.lastAckedSeq,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bondParticipant => $composableBuilder(
    column: $table.bondParticipant,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastStatusJson => $composableBuilder(
    column: $table.lastStatusJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastSeenMs => $composableBuilder(
    column: $table.lastSeenMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastSyncedMs => $composableBuilder(
    column: $table.lastSyncedMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DeviceStatesTableOrderingComposer
    extends Composer<_$AppDatabase, $DeviceStatesTable> {
  $$DeviceStatesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get epoch => $composableBuilder(
    column: $table.epoch,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastAckedSeq => $composableBuilder(
    column: $table.lastAckedSeq,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bondParticipant => $composableBuilder(
    column: $table.bondParticipant,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastStatusJson => $composableBuilder(
    column: $table.lastStatusJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastSeenMs => $composableBuilder(
    column: $table.lastSeenMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastSyncedMs => $composableBuilder(
    column: $table.lastSyncedMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DeviceStatesTableAnnotationComposer
    extends Composer<_$AppDatabase, $DeviceStatesTable> {
  $$DeviceStatesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<int> get epoch =>
      $composableBuilder(column: $table.epoch, builder: (column) => column);

  GeneratedColumn<int> get lastAckedSeq => $composableBuilder(
    column: $table.lastAckedSeq,
    builder: (column) => column,
  );

  GeneratedColumn<String> get bondParticipant => $composableBuilder(
    column: $table.bondParticipant,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastStatusJson => $composableBuilder(
    column: $table.lastStatusJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastSeenMs => $composableBuilder(
    column: $table.lastSeenMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastSyncedMs => $composableBuilder(
    column: $table.lastSyncedMs,
    builder: (column) => column,
  );
}

class $$DeviceStatesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DeviceStatesTable,
          DeviceStateRow,
          $$DeviceStatesTableFilterComposer,
          $$DeviceStatesTableOrderingComposer,
          $$DeviceStatesTableAnnotationComposer,
          $$DeviceStatesTableCreateCompanionBuilder,
          $$DeviceStatesTableUpdateCompanionBuilder,
          (
            DeviceStateRow,
            BaseReferences<_$AppDatabase, $DeviceStatesTable, DeviceStateRow>,
          ),
          DeviceStateRow,
          PrefetchHooks Function()
        > {
  $$DeviceStatesTableTableManager(_$AppDatabase db, $DeviceStatesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DeviceStatesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DeviceStatesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DeviceStatesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> deviceId = const Value.absent(),
                Value<int> epoch = const Value.absent(),
                Value<int> lastAckedSeq = const Value.absent(),
                Value<String?> bondParticipant = const Value.absent(),
                Value<String?> lastStatusJson = const Value.absent(),
                Value<int?> lastSeenMs = const Value.absent(),
                Value<int?> lastSyncedMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DeviceStatesCompanion(
                deviceId: deviceId,
                epoch: epoch,
                lastAckedSeq: lastAckedSeq,
                bondParticipant: bondParticipant,
                lastStatusJson: lastStatusJson,
                lastSeenMs: lastSeenMs,
                lastSyncedMs: lastSyncedMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String deviceId,
                Value<int> epoch = const Value.absent(),
                Value<int> lastAckedSeq = const Value.absent(),
                Value<String?> bondParticipant = const Value.absent(),
                Value<String?> lastStatusJson = const Value.absent(),
                Value<int?> lastSeenMs = const Value.absent(),
                Value<int?> lastSyncedMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DeviceStatesCompanion.insert(
                deviceId: deviceId,
                epoch: epoch,
                lastAckedSeq: lastAckedSeq,
                bondParticipant: bondParticipant,
                lastStatusJson: lastStatusJson,
                lastSeenMs: lastSeenMs,
                lastSyncedMs: lastSyncedMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DeviceStatesTable, DeviceStateRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $DeviceStatesTable,
                    DeviceStateRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DeviceStatesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DeviceStatesTable,
      DeviceStateRow,
      $$DeviceStatesTableFilterComposer,
      $$DeviceStatesTableOrderingComposer,
      $$DeviceStatesTableAnnotationComposer,
      $$DeviceStatesTableCreateCompanionBuilder,
      $$DeviceStatesTableUpdateCompanionBuilder,
      (
        DeviceStateRow,
        BaseReferences<_$AppDatabase, $DeviceStatesTable, DeviceStateRow>,
      ),
      DeviceStateRow,
      PrefetchHooks Function()
    >;
typedef $$SessionsTableCreateCompanionBuilder = SessionsCompanion Function({
  required String sessionId,
  Value<String?> momentEventId,
  required int startedAtMs,
  required int endedAtMs,
  required int plannedBreaths,
  required int completedBreaths,
  required bool endedEarly,
  required int patternInSec,
  required int patternOutSec,
  Value<int> rowid,
});
typedef $$SessionsTableUpdateCompanionBuilder = SessionsCompanion Function({
  Value<String> sessionId,
  Value<String?> momentEventId,
  Value<int> startedAtMs,
  Value<int> endedAtMs,
  Value<int> plannedBreaths,
  Value<int> completedBreaths,
  Value<bool> endedEarly,
  Value<int> patternInSec,
  Value<int> patternOutSec,
  Value<int> rowid,
});

class $$SessionsTableFilterComposer
    extends Composer<_$AppDatabase, $SessionsTable> {
  $$SessionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get sessionId => $composableBuilder(
    column: $table.sessionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get momentEventId => $composableBuilder(
    column: $table.momentEventId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startedAtMs => $composableBuilder(
    column: $table.startedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endedAtMs => $composableBuilder(
    column: $table.endedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get plannedBreaths => $composableBuilder(
    column: $table.plannedBreaths,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get completedBreaths => $composableBuilder(
    column: $table.completedBreaths,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get endedEarly => $composableBuilder(
    column: $table.endedEarly,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get patternInSec => $composableBuilder(
    column: $table.patternInSec,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get patternOutSec => $composableBuilder(
    column: $table.patternOutSec,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SessionsTableOrderingComposer
    extends Composer<_$AppDatabase, $SessionsTable> {
  $$SessionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get sessionId => $composableBuilder(
    column: $table.sessionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get momentEventId => $composableBuilder(
    column: $table.momentEventId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startedAtMs => $composableBuilder(
    column: $table.startedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endedAtMs => $composableBuilder(
    column: $table.endedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get plannedBreaths => $composableBuilder(
    column: $table.plannedBreaths,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get completedBreaths => $composableBuilder(
    column: $table.completedBreaths,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get endedEarly => $composableBuilder(
    column: $table.endedEarly,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get patternInSec => $composableBuilder(
    column: $table.patternInSec,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get patternOutSec => $composableBuilder(
    column: $table.patternOutSec,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SessionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SessionsTable> {
  $$SessionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get sessionId =>
      $composableBuilder(column: $table.sessionId, builder: (column) => column);

  GeneratedColumn<String> get momentEventId => $composableBuilder(
    column: $table.momentEventId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get startedAtMs => $composableBuilder(
    column: $table.startedAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get endedAtMs =>
      $composableBuilder(column: $table.endedAtMs, builder: (column) => column);

  GeneratedColumn<int> get plannedBreaths => $composableBuilder(
    column: $table.plannedBreaths,
    builder: (column) => column,
  );

  GeneratedColumn<int> get completedBreaths => $composableBuilder(
    column: $table.completedBreaths,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get endedEarly => $composableBuilder(
    column: $table.endedEarly,
    builder: (column) => column,
  );

  GeneratedColumn<int> get patternInSec => $composableBuilder(
    column: $table.patternInSec,
    builder: (column) => column,
  );

  GeneratedColumn<int> get patternOutSec => $composableBuilder(
    column: $table.patternOutSec,
    builder: (column) => column,
  );
}

class $$SessionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SessionsTable,
          SessionRow,
          $$SessionsTableFilterComposer,
          $$SessionsTableOrderingComposer,
          $$SessionsTableAnnotationComposer,
          $$SessionsTableCreateCompanionBuilder,
          $$SessionsTableUpdateCompanionBuilder,
          (
            SessionRow,
            BaseReferences<_$AppDatabase, $SessionsTable, SessionRow>,
          ),
          SessionRow,
          PrefetchHooks Function()
        > {
  $$SessionsTableTableManager(_$AppDatabase db, $SessionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SessionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SessionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SessionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> sessionId = const Value.absent(),
                Value<String?> momentEventId = const Value.absent(),
                Value<int> startedAtMs = const Value.absent(),
                Value<int> endedAtMs = const Value.absent(),
                Value<int> plannedBreaths = const Value.absent(),
                Value<int> completedBreaths = const Value.absent(),
                Value<bool> endedEarly = const Value.absent(),
                Value<int> patternInSec = const Value.absent(),
                Value<int> patternOutSec = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SessionsCompanion(
                sessionId: sessionId,
                momentEventId: momentEventId,
                startedAtMs: startedAtMs,
                endedAtMs: endedAtMs,
                plannedBreaths: plannedBreaths,
                completedBreaths: completedBreaths,
                endedEarly: endedEarly,
                patternInSec: patternInSec,
                patternOutSec: patternOutSec,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String sessionId,
                Value<String?> momentEventId = const Value.absent(),
                required int startedAtMs,
                required int endedAtMs,
                required int plannedBreaths,
                required int completedBreaths,
                required bool endedEarly,
                required int patternInSec,
                required int patternOutSec,
                Value<int> rowid = const Value.absent(),
              }) => SessionsCompanion.insert(
                sessionId: sessionId,
                momentEventId: momentEventId,
                startedAtMs: startedAtMs,
                endedAtMs: endedAtMs,
                plannedBreaths: plannedBreaths,
                completedBreaths: completedBreaths,
                endedEarly: endedEarly,
                patternInSec: patternInSec,
                patternOutSec: patternOutSec,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SessionsTable, SessionRow>(table),
                  BaseReferences<_$AppDatabase, $SessionsTable, SessionRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SessionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SessionsTable,
      SessionRow,
      $$SessionsTableFilterComposer,
      $$SessionsTableOrderingComposer,
      $$SessionsTableAnnotationComposer,
      $$SessionsTableCreateCompanionBuilder,
      $$SessionsTableUpdateCompanionBuilder,
      (SessionRow, BaseReferences<_$AppDatabase, $SessionsTable, SessionRow>),
      SessionRow,
      PrefetchHooks Function()
    >;
typedef $$CheckinsTableCreateCompanionBuilder = CheckinsCompanion Function({
  required String checkinId,
  Value<String?> sessionId,
  required String answer,
  required int atMs,
  Value<int> rowid,
});
typedef $$CheckinsTableUpdateCompanionBuilder = CheckinsCompanion Function({
  Value<String> checkinId,
  Value<String?> sessionId,
  Value<String> answer,
  Value<int> atMs,
  Value<int> rowid,
});

class $$CheckinsTableFilterComposer
    extends Composer<_$AppDatabase, $CheckinsTable> {
  $$CheckinsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get checkinId => $composableBuilder(
    column: $table.checkinId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sessionId => $composableBuilder(
    column: $table.sessionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get answer => $composableBuilder(
    column: $table.answer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get atMs => $composableBuilder(
    column: $table.atMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CheckinsTableOrderingComposer
    extends Composer<_$AppDatabase, $CheckinsTable> {
  $$CheckinsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get checkinId => $composableBuilder(
    column: $table.checkinId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sessionId => $composableBuilder(
    column: $table.sessionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get answer => $composableBuilder(
    column: $table.answer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get atMs => $composableBuilder(
    column: $table.atMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CheckinsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CheckinsTable> {
  $$CheckinsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get checkinId =>
      $composableBuilder(column: $table.checkinId, builder: (column) => column);

  GeneratedColumn<String> get sessionId =>
      $composableBuilder(column: $table.sessionId, builder: (column) => column);

  GeneratedColumn<String> get answer =>
      $composableBuilder(column: $table.answer, builder: (column) => column);

  GeneratedColumn<int> get atMs =>
      $composableBuilder(column: $table.atMs, builder: (column) => column);
}

class $$CheckinsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CheckinsTable,
          CheckinRow,
          $$CheckinsTableFilterComposer,
          $$CheckinsTableOrderingComposer,
          $$CheckinsTableAnnotationComposer,
          $$CheckinsTableCreateCompanionBuilder,
          $$CheckinsTableUpdateCompanionBuilder,
          (
            CheckinRow,
            BaseReferences<_$AppDatabase, $CheckinsTable, CheckinRow>,
          ),
          CheckinRow,
          PrefetchHooks Function()
        > {
  $$CheckinsTableTableManager(_$AppDatabase db, $CheckinsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CheckinsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CheckinsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CheckinsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> checkinId = const Value.absent(),
                Value<String?> sessionId = const Value.absent(),
                Value<String> answer = const Value.absent(),
                Value<int> atMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CheckinsCompanion(
                checkinId: checkinId,
                sessionId: sessionId,
                answer: answer,
                atMs: atMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String checkinId,
                Value<String?> sessionId = const Value.absent(),
                required String answer,
                required int atMs,
                Value<int> rowid = const Value.absent(),
              }) => CheckinsCompanion.insert(
                checkinId: checkinId,
                sessionId: sessionId,
                answer: answer,
                atMs: atMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CheckinsTable, CheckinRow>(table),
                  BaseReferences<_$AppDatabase, $CheckinsTable, CheckinRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CheckinsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CheckinsTable,
      CheckinRow,
      $$CheckinsTableFilterComposer,
      $$CheckinsTableOrderingComposer,
      $$CheckinsTableAnnotationComposer,
      $$CheckinsTableCreateCompanionBuilder,
      $$CheckinsTableUpdateCompanionBuilder,
      (CheckinRow, BaseReferences<_$AppDatabase, $CheckinsTable, CheckinRow>),
      CheckinRow,
      PrefetchHooks Function()
    >;
typedef $$ConsentsTableCreateCompanionBuilder = ConsentsCompanion Function({
  Value<int> id,
  required String purpose,
  required String version,
  required bool granted,
  required int atMs,
});
typedef $$ConsentsTableUpdateCompanionBuilder = ConsentsCompanion Function({
  Value<int> id,
  Value<String> purpose,
  Value<String> version,
  Value<bool> granted,
  Value<int> atMs,
});

class $$ConsentsTableFilterComposer
    extends Composer<_$AppDatabase, $ConsentsTable> {
  $$ConsentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get purpose => $composableBuilder(
    column: $table.purpose,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get granted => $composableBuilder(
    column: $table.granted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get atMs => $composableBuilder(
    column: $table.atMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ConsentsTableOrderingComposer
    extends Composer<_$AppDatabase, $ConsentsTable> {
  $$ConsentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get purpose => $composableBuilder(
    column: $table.purpose,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get granted => $composableBuilder(
    column: $table.granted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get atMs => $composableBuilder(
    column: $table.atMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ConsentsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ConsentsTable> {
  $$ConsentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get purpose =>
      $composableBuilder(column: $table.purpose, builder: (column) => column);

  GeneratedColumn<String> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<bool> get granted =>
      $composableBuilder(column: $table.granted, builder: (column) => column);

  GeneratedColumn<int> get atMs =>
      $composableBuilder(column: $table.atMs, builder: (column) => column);
}

class $$ConsentsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ConsentsTable,
          ConsentRow,
          $$ConsentsTableFilterComposer,
          $$ConsentsTableOrderingComposer,
          $$ConsentsTableAnnotationComposer,
          $$ConsentsTableCreateCompanionBuilder,
          $$ConsentsTableUpdateCompanionBuilder,
          (
            ConsentRow,
            BaseReferences<_$AppDatabase, $ConsentsTable, ConsentRow>,
          ),
          ConsentRow,
          PrefetchHooks Function()
        > {
  $$ConsentsTableTableManager(_$AppDatabase db, $ConsentsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ConsentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ConsentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ConsentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> purpose = const Value.absent(),
                Value<String> version = const Value.absent(),
                Value<bool> granted = const Value.absent(),
                Value<int> atMs = const Value.absent(),
              }) => ConsentsCompanion(
                id: id,
                purpose: purpose,
                version: version,
                granted: granted,
                atMs: atMs,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String purpose,
                required String version,
                required bool granted,
                required int atMs,
              }) => ConsentsCompanion.insert(
                id: id,
                purpose: purpose,
                version: version,
                granted: granted,
                atMs: atMs,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ConsentsTable, ConsentRow>(table),
                  BaseReferences<_$AppDatabase, $ConsentsTable, ConsentRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ConsentsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ConsentsTable,
      ConsentRow,
      $$ConsentsTableFilterComposer,
      $$ConsentsTableOrderingComposer,
      $$ConsentsTableAnnotationComposer,
      $$ConsentsTableCreateCompanionBuilder,
      $$ConsentsTableUpdateCompanionBuilder,
      (ConsentRow, BaseReferences<_$AppDatabase, $ConsentsTable, ConsentRow>),
      ConsentRow,
      PrefetchHooks Function()
    >;
typedef $$OutboxTableCreateCompanionBuilder = OutboxCompanion Function({
  Value<int> id,
  required String kind,
  required String ref,
  required int createdAtMs,
  Value<int> attempts,
  Value<int?> nextTryAtMs,
  Value<int?> sentAtMs,
  Value<String?> lastError,
});
typedef $$OutboxTableUpdateCompanionBuilder = OutboxCompanion Function({
  Value<int> id,
  Value<String> kind,
  Value<String> ref,
  Value<int> createdAtMs,
  Value<int> attempts,
  Value<int?> nextTryAtMs,
  Value<int?> sentAtMs,
  Value<String?> lastError,
});

class $$OutboxTableFilterComposer
    extends Composer<_$AppDatabase, $OutboxTable> {
  $$OutboxTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ref => $composableBuilder(
    column: $table.ref,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get nextTryAtMs => $composableBuilder(
    column: $table.nextTryAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sentAtMs => $composableBuilder(
    column: $table.sentAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnFilters(column),
  );
}

class $$OutboxTableOrderingComposer
    extends Composer<_$AppDatabase, $OutboxTable> {
  $$OutboxTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ref => $composableBuilder(
    column: $table.ref,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get nextTryAtMs => $composableBuilder(
    column: $table.nextTryAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sentAtMs => $composableBuilder(
    column: $table.sentAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$OutboxTableAnnotationComposer
    extends Composer<_$AppDatabase, $OutboxTable> {
  $$OutboxTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get ref =>
      $composableBuilder(column: $table.ref, builder: (column) => column);

  GeneratedColumn<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get attempts =>
      $composableBuilder(column: $table.attempts, builder: (column) => column);

  GeneratedColumn<int> get nextTryAtMs => $composableBuilder(
    column: $table.nextTryAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sentAtMs =>
      $composableBuilder(column: $table.sentAtMs, builder: (column) => column);

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);
}

class $$OutboxTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $OutboxTable,
          OutboxRow,
          $$OutboxTableFilterComposer,
          $$OutboxTableOrderingComposer,
          $$OutboxTableAnnotationComposer,
          $$OutboxTableCreateCompanionBuilder,
          $$OutboxTableUpdateCompanionBuilder,
          (OutboxRow, BaseReferences<_$AppDatabase, $OutboxTable, OutboxRow>),
          OutboxRow,
          PrefetchHooks Function()
        > {
  $$OutboxTableTableManager(_$AppDatabase db, $OutboxTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OutboxTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OutboxTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OutboxTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> ref = const Value.absent(),
                Value<int> createdAtMs = const Value.absent(),
                Value<int> attempts = const Value.absent(),
                Value<int?> nextTryAtMs = const Value.absent(),
                Value<int?> sentAtMs = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
              }) => OutboxCompanion(
                id: id,
                kind: kind,
                ref: ref,
                createdAtMs: createdAtMs,
                attempts: attempts,
                nextTryAtMs: nextTryAtMs,
                sentAtMs: sentAtMs,
                lastError: lastError,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String kind,
                required String ref,
                required int createdAtMs,
                Value<int> attempts = const Value.absent(),
                Value<int?> nextTryAtMs = const Value.absent(),
                Value<int?> sentAtMs = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
              }) => OutboxCompanion.insert(
                id: id,
                kind: kind,
                ref: ref,
                createdAtMs: createdAtMs,
                attempts: attempts,
                nextTryAtMs: nextTryAtMs,
                sentAtMs: sentAtMs,
                lastError: lastError,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$OutboxTable, OutboxRow>(table),
                  BaseReferences<_$AppDatabase, $OutboxTable, OutboxRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$OutboxTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $OutboxTable,
      OutboxRow,
      $$OutboxTableFilterComposer,
      $$OutboxTableOrderingComposer,
      $$OutboxTableAnnotationComposer,
      $$OutboxTableCreateCompanionBuilder,
      $$OutboxTableUpdateCompanionBuilder,
      (OutboxRow, BaseReferences<_$AppDatabase, $OutboxTable, OutboxRow>),
      OutboxRow,
      PrefetchHooks Function()
    >;
typedef $$SyncLogTableCreateCompanionBuilder = SyncLogCompanion Function({
  Value<int> id,
  required int atMs,
  required String dir,
  required String body,
});
typedef $$SyncLogTableUpdateCompanionBuilder = SyncLogCompanion Function({
  Value<int> id,
  Value<int> atMs,
  Value<String> dir,
  Value<String> body,
});

class $$SyncLogTableFilterComposer
    extends Composer<_$AppDatabase, $SyncLogTable> {
  $$SyncLogTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get atMs => $composableBuilder(
    column: $table.atMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dir => $composableBuilder(
    column: $table.dir,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncLogTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncLogTable> {
  $$SyncLogTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get atMs => $composableBuilder(
    column: $table.atMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dir => $composableBuilder(
    column: $table.dir,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncLogTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncLogTable> {
  $$SyncLogTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get atMs =>
      $composableBuilder(column: $table.atMs, builder: (column) => column);

  GeneratedColumn<String> get dir =>
      $composableBuilder(column: $table.dir, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);
}

class $$SyncLogTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncLogTable,
          SyncLogRow,
          $$SyncLogTableFilterComposer,
          $$SyncLogTableOrderingComposer,
          $$SyncLogTableAnnotationComposer,
          $$SyncLogTableCreateCompanionBuilder,
          $$SyncLogTableUpdateCompanionBuilder,
          (
            SyncLogRow,
            BaseReferences<_$AppDatabase, $SyncLogTable, SyncLogRow>,
          ),
          SyncLogRow,
          PrefetchHooks Function()
        > {
  $$SyncLogTableTableManager(_$AppDatabase db, $SyncLogTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncLogTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncLogTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncLogTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> atMs = const Value.absent(),
            Value<String> dir = const Value.absent(),
            Value<String> body = const Value.absent(),
          }) => SyncLogCompanion(id: id, atMs: atMs, dir: dir, body: body),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int atMs,
                required String dir,
                required String body,
              }) => SyncLogCompanion.insert(
                id: id,
                atMs: atMs,
                dir: dir,
                body: body,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncLogTable, SyncLogRow>(table),
                  BaseReferences<_$AppDatabase, $SyncLogTable, SyncLogRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncLogTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncLogTable,
      SyncLogRow,
      $$SyncLogTableFilterComposer,
      $$SyncLogTableOrderingComposer,
      $$SyncLogTableAnnotationComposer,
      $$SyncLogTableCreateCompanionBuilder,
      $$SyncLogTableUpdateCompanionBuilder,
      (SyncLogRow, BaseReferences<_$AppDatabase, $SyncLogTable, SyncLogRow>),
      SyncLogRow,
      PrefetchHooks Function()
    >;
typedef $$SyncHistoryTableCreateCompanionBuilder =
    SyncHistoryCompanion Function({
      Value<int> id,
      required int atMs,
      required int count,
    });
typedef $$SyncHistoryTableUpdateCompanionBuilder =
    SyncHistoryCompanion Function({
      Value<int> id,
      Value<int> atMs,
      Value<int> count,
    });

class $$SyncHistoryTableFilterComposer
    extends Composer<_$AppDatabase, $SyncHistoryTable> {
  $$SyncHistoryTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get atMs => $composableBuilder(
    column: $table.atMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get count => $composableBuilder(
    column: $table.count,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncHistoryTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncHistoryTable> {
  $$SyncHistoryTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get atMs => $composableBuilder(
    column: $table.atMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get count => $composableBuilder(
    column: $table.count,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncHistoryTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncHistoryTable> {
  $$SyncHistoryTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get atMs =>
      $composableBuilder(column: $table.atMs, builder: (column) => column);

  GeneratedColumn<int> get count =>
      $composableBuilder(column: $table.count, builder: (column) => column);
}

class $$SyncHistoryTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncHistoryTable,
          SyncHistoryRow,
          $$SyncHistoryTableFilterComposer,
          $$SyncHistoryTableOrderingComposer,
          $$SyncHistoryTableAnnotationComposer,
          $$SyncHistoryTableCreateCompanionBuilder,
          $$SyncHistoryTableUpdateCompanionBuilder,
          (
            SyncHistoryRow,
            BaseReferences<_$AppDatabase, $SyncHistoryTable, SyncHistoryRow>,
          ),
          SyncHistoryRow,
          PrefetchHooks Function()
        > {
  $$SyncHistoryTableTableManager(_$AppDatabase db, $SyncHistoryTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncHistoryTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncHistoryTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncHistoryTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> atMs = const Value.absent(),
            Value<int> count = const Value.absent(),
          }) => SyncHistoryCompanion(id: id, atMs: atMs, count: count),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required int atMs,
            required int count,
          }) => SyncHistoryCompanion.insert(id: id, atMs: atMs, count: count),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncHistoryTable, SyncHistoryRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $SyncHistoryTable,
                    SyncHistoryRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncHistoryTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncHistoryTable,
      SyncHistoryRow,
      $$SyncHistoryTableFilterComposer,
      $$SyncHistoryTableOrderingComposer,
      $$SyncHistoryTableAnnotationComposer,
      $$SyncHistoryTableCreateCompanionBuilder,
      $$SyncHistoryTableUpdateCompanionBuilder,
      (
        SyncHistoryRow,
        BaseReferences<_$AppDatabase, $SyncHistoryTable, SyncHistoryRow>,
      ),
      SyncHistoryRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$EventsTableTableManager get events =>
      $$EventsTableTableManager(_db, _db.events);
  $$DeviceStatesTableTableManager get deviceStates =>
      $$DeviceStatesTableTableManager(_db, _db.deviceStates);
  $$SessionsTableTableManager get sessions =>
      $$SessionsTableTableManager(_db, _db.sessions);
  $$CheckinsTableTableManager get checkins =>
      $$CheckinsTableTableManager(_db, _db.checkins);
  $$ConsentsTableTableManager get consents =>
      $$ConsentsTableTableManager(_db, _db.consents);
  $$OutboxTableTableManager get outbox =>
      $$OutboxTableTableManager(_db, _db.outbox);
  $$SyncLogTableTableManager get syncLog =>
      $$SyncLogTableTableManager(_db, _db.syncLog);
  $$SyncHistoryTableTableManager get syncHistory =>
      $$SyncHistoryTableTableManager(_db, _db.syncHistory);
}
