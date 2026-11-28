// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $CachedRoutesTable extends CachedRoutes
    with TableInfo<$CachedRoutesTable, CachedRoute> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedRoutesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _rutaIdMeta = const VerificationMeta('rutaId');
  @override
  late final GeneratedColumn<int> rutaId = GeneratedColumn<int>(
    'ruta_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fechaProgramadaMeta = const VerificationMeta(
    'fechaProgramada',
  );
  @override
  late final GeneratedColumn<String> fechaProgramada = GeneratedColumn<String>(
    'fecha_programada',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _guardadaEnMeta = const VerificationMeta(
    'guardadaEn',
  );
  @override
  late final GeneratedColumn<DateTime> guardadaEn = GeneratedColumn<DateTime>(
    'guardada_en',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    rutaId,
    fechaProgramada,
    payload,
    guardadaEn,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_routes';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedRoute> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('ruta_id')) {
      context.handle(
        _rutaIdMeta,
        rutaId.isAcceptableOrUnknown(data['ruta_id']!, _rutaIdMeta),
      );
    }
    if (data.containsKey('fecha_programada')) {
      context.handle(
        _fechaProgramadaMeta,
        fechaProgramada.isAcceptableOrUnknown(
          data['fecha_programada']!,
          _fechaProgramadaMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_fechaProgramadaMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('guardada_en')) {
      context.handle(
        _guardadaEnMeta,
        guardadaEn.isAcceptableOrUnknown(data['guardada_en']!, _guardadaEnMeta),
      );
    } else if (isInserting) {
      context.missing(_guardadaEnMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {rutaId};
  @override
  CachedRoute map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedRoute(
      rutaId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ruta_id'],
      )!,
      fechaProgramada: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fecha_programada'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      guardadaEn: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}guardada_en'],
      )!,
    );
  }

  @override
  $CachedRoutesTable createAlias(String alias) {
    return $CachedRoutesTable(attachedDatabase, alias);
  }
}

class CachedRoute extends DataClass implements Insertable<CachedRoute> {
  final int rutaId;
  final String fechaProgramada;
  final String payload;
  final DateTime guardadaEn;
  const CachedRoute({
    required this.rutaId,
    required this.fechaProgramada,
    required this.payload,
    required this.guardadaEn,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['ruta_id'] = Variable<int>(rutaId);
    map['fecha_programada'] = Variable<String>(fechaProgramada);
    map['payload'] = Variable<String>(payload);
    map['guardada_en'] = Variable<DateTime>(guardadaEn);
    return map;
  }

  CachedRoutesCompanion toCompanion(bool nullToAbsent) {
    return CachedRoutesCompanion(
      rutaId: Value(rutaId),
      fechaProgramada: Value(fechaProgramada),
      payload: Value(payload),
      guardadaEn: Value(guardadaEn),
    );
  }

  factory CachedRoute.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedRoute(
      rutaId: serializer.fromJson<int>(json['rutaId']),
      fechaProgramada: serializer.fromJson<String>(json['fechaProgramada']),
      payload: serializer.fromJson<String>(json['payload']),
      guardadaEn: serializer.fromJson<DateTime>(json['guardadaEn']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'rutaId': serializer.toJson<int>(rutaId),
      'fechaProgramada': serializer.toJson<String>(fechaProgramada),
      'payload': serializer.toJson<String>(payload),
      'guardadaEn': serializer.toJson<DateTime>(guardadaEn),
    };
  }

  CachedRoute copyWith({
    int? rutaId,
    String? fechaProgramada,
    String? payload,
    DateTime? guardadaEn,
  }) => CachedRoute(
    rutaId: rutaId ?? this.rutaId,
    fechaProgramada: fechaProgramada ?? this.fechaProgramada,
    payload: payload ?? this.payload,
    guardadaEn: guardadaEn ?? this.guardadaEn,
  );
  CachedRoute copyWithCompanion(CachedRoutesCompanion data) {
    return CachedRoute(
      rutaId: data.rutaId.present ? data.rutaId.value : this.rutaId,
      fechaProgramada: data.fechaProgramada.present
          ? data.fechaProgramada.value
          : this.fechaProgramada,
      payload: data.payload.present ? data.payload.value : this.payload,
      guardadaEn: data.guardadaEn.present
          ? data.guardadaEn.value
          : this.guardadaEn,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedRoute(')
          ..write('rutaId: $rutaId, ')
          ..write('fechaProgramada: $fechaProgramada, ')
          ..write('payload: $payload, ')
          ..write('guardadaEn: $guardadaEn')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(rutaId, fechaProgramada, payload, guardadaEn);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedRoute &&
          other.rutaId == this.rutaId &&
          other.fechaProgramada == this.fechaProgramada &&
          other.payload == this.payload &&
          other.guardadaEn == this.guardadaEn);
}

class CachedRoutesCompanion extends UpdateCompanion<CachedRoute> {
  final Value<int> rutaId;
  final Value<String> fechaProgramada;
  final Value<String> payload;
  final Value<DateTime> guardadaEn;
  const CachedRoutesCompanion({
    this.rutaId = const Value.absent(),
    this.fechaProgramada = const Value.absent(),
    this.payload = const Value.absent(),
    this.guardadaEn = const Value.absent(),
  });
  CachedRoutesCompanion.insert({
    this.rutaId = const Value.absent(),
    required String fechaProgramada,
    required String payload,
    required DateTime guardadaEn,
  }) : fechaProgramada = Value(fechaProgramada),
       payload = Value(payload),
       guardadaEn = Value(guardadaEn);
  static Insertable<CachedRoute> custom({
    Expression<int>? rutaId,
    Expression<String>? fechaProgramada,
    Expression<String>? payload,
    Expression<DateTime>? guardadaEn,
  }) {
    return RawValuesInsertable({
      if (rutaId != null) 'ruta_id': rutaId,
      if (fechaProgramada != null) 'fecha_programada': fechaProgramada,
      if (payload != null) 'payload': payload,
      if (guardadaEn != null) 'guardada_en': guardadaEn,
    });
  }

  CachedRoutesCompanion copyWith({
    Value<int>? rutaId,
    Value<String>? fechaProgramada,
    Value<String>? payload,
    Value<DateTime>? guardadaEn,
  }) {
    return CachedRoutesCompanion(
      rutaId: rutaId ?? this.rutaId,
      fechaProgramada: fechaProgramada ?? this.fechaProgramada,
      payload: payload ?? this.payload,
      guardadaEn: guardadaEn ?? this.guardadaEn,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (rutaId.present) {
      map['ruta_id'] = Variable<int>(rutaId.value);
    }
    if (fechaProgramada.present) {
      map['fecha_programada'] = Variable<String>(fechaProgramada.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (guardadaEn.present) {
      map['guardada_en'] = Variable<DateTime>(guardadaEn.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedRoutesCompanion(')
          ..write('rutaId: $rutaId, ')
          ..write('fechaProgramada: $fechaProgramada, ')
          ..write('payload: $payload, ')
          ..write('guardadaEn: $guardadaEn')
          ..write(')'))
        .toString();
  }
}

class $PendingCollectionsOutboxTable extends PendingCollectionsOutbox
    with TableInfo<$PendingCollectionsOutboxTable, PendingCollection> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PendingCollectionsOutboxTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _syncUuidMeta = const VerificationMeta(
    'syncUuid',
  );
  @override
  late final GeneratedColumn<String> syncUuid = GeneratedColumn<String>(
    'sync_uuid',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rutaIdMeta = const VerificationMeta('rutaId');
  @override
  late final GeneratedColumn<int> rutaId = GeneratedColumn<int>(
    'ruta_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _puntoIdMeta = const VerificationMeta(
    'puntoId',
  );
  @override
  late final GeneratedColumn<int> puntoId = GeneratedColumn<int>(
    'punto_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _collectedAtMeta = const VerificationMeta(
    'collectedAt',
  );
  @override
  late final GeneratedColumn<DateTime> collectedAt = GeneratedColumn<DateTime>(
    'collected_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _observacionesMeta = const VerificationMeta(
    'observaciones',
  );
  @override
  late final GeneratedColumn<String> observaciones = GeneratedColumn<String>(
    'observaciones',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _intentosMeta = const VerificationMeta(
    'intentos',
  );
  @override
  late final GeneratedColumn<int> intentos = GeneratedColumn<int>(
    'intentos',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _ultimoErrorMeta = const VerificationMeta(
    'ultimoError',
  );
  @override
  late final GeneratedColumn<String> ultimoError = GeneratedColumn<String>(
    'ultimo_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<int> userId = GeneratedColumn<int>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _estadoMeta = const VerificationMeta('estado');
  @override
  late final GeneratedColumn<String> estado = GeneratedColumn<String>(
    'estado',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pendiente'),
  );
  static const VerificationMeta _proximoIntentoMeta = const VerificationMeta(
    'proximoIntento',
  );
  @override
  late final GeneratedColumn<DateTime> proximoIntento =
      GeneratedColumn<DateTime>(
        'proximo_intento',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _codigoErrorMeta = const VerificationMeta(
    'codigoError',
  );
  @override
  late final GeneratedColumn<int> codigoError = GeneratedColumn<int>(
    'codigo_error',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tipoMeta = const VerificationMeta('tipo');
  @override
  late final GeneratedColumn<String> tipo = GeneratedColumn<String>(
    'tipo',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(tipoRecoleccion),
  );
  static const VerificationMeta _datosMeta = const VerificationMeta('datos');
  @override
  late final GeneratedColumn<String> datos = GeneratedColumn<String>(
    'datos',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    syncUuid,
    rutaId,
    puntoId,
    collectedAt,
    observaciones,
    intentos,
    ultimoError,
    userId,
    estado,
    proximoIntento,
    codigoError,
    tipo,
    datos,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pending_collections';
  @override
  VerificationContext validateIntegrity(
    Insertable<PendingCollection> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('sync_uuid')) {
      context.handle(
        _syncUuidMeta,
        syncUuid.isAcceptableOrUnknown(data['sync_uuid']!, _syncUuidMeta),
      );
    } else if (isInserting) {
      context.missing(_syncUuidMeta);
    }
    if (data.containsKey('ruta_id')) {
      context.handle(
        _rutaIdMeta,
        rutaId.isAcceptableOrUnknown(data['ruta_id']!, _rutaIdMeta),
      );
    } else if (isInserting) {
      context.missing(_rutaIdMeta);
    }
    if (data.containsKey('punto_id')) {
      context.handle(
        _puntoIdMeta,
        puntoId.isAcceptableOrUnknown(data['punto_id']!, _puntoIdMeta),
      );
    } else if (isInserting) {
      context.missing(_puntoIdMeta);
    }
    if (data.containsKey('collected_at')) {
      context.handle(
        _collectedAtMeta,
        collectedAt.isAcceptableOrUnknown(
          data['collected_at']!,
          _collectedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_collectedAtMeta);
    }
    if (data.containsKey('observaciones')) {
      context.handle(
        _observacionesMeta,
        observaciones.isAcceptableOrUnknown(
          data['observaciones']!,
          _observacionesMeta,
        ),
      );
    }
    if (data.containsKey('intentos')) {
      context.handle(
        _intentosMeta,
        intentos.isAcceptableOrUnknown(data['intentos']!, _intentosMeta),
      );
    }
    if (data.containsKey('ultimo_error')) {
      context.handle(
        _ultimoErrorMeta,
        ultimoError.isAcceptableOrUnknown(
          data['ultimo_error']!,
          _ultimoErrorMeta,
        ),
      );
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('estado')) {
      context.handle(
        _estadoMeta,
        estado.isAcceptableOrUnknown(data['estado']!, _estadoMeta),
      );
    }
    if (data.containsKey('proximo_intento')) {
      context.handle(
        _proximoIntentoMeta,
        proximoIntento.isAcceptableOrUnknown(
          data['proximo_intento']!,
          _proximoIntentoMeta,
        ),
      );
    }
    if (data.containsKey('codigo_error')) {
      context.handle(
        _codigoErrorMeta,
        codigoError.isAcceptableOrUnknown(
          data['codigo_error']!,
          _codigoErrorMeta,
        ),
      );
    }
    if (data.containsKey('tipo')) {
      context.handle(
        _tipoMeta,
        tipo.isAcceptableOrUnknown(data['tipo']!, _tipoMeta),
      );
    }
    if (data.containsKey('datos')) {
      context.handle(
        _datosMeta,
        datos.isAcceptableOrUnknown(data['datos']!, _datosMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {syncUuid};
  @override
  PendingCollection map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PendingCollection(
      syncUuid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_uuid'],
      )!,
      rutaId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ruta_id'],
      )!,
      puntoId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}punto_id'],
      )!,
      collectedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}collected_at'],
      )!,
      observaciones: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}observaciones'],
      ),
      intentos: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}intentos'],
      )!,
      ultimoError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ultimo_error'],
      ),
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}user_id'],
      )!,
      estado: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}estado'],
      )!,
      proximoIntento: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}proximo_intento'],
      ),
      codigoError: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}codigo_error'],
      ),
      tipo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tipo'],
      )!,
      datos: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}datos'],
      ),
    );
  }

  @override
  $PendingCollectionsOutboxTable createAlias(String alias) {
    return $PendingCollectionsOutboxTable(attachedDatabase, alias);
  }
}

class PendingCollection extends DataClass
    implements Insertable<PendingCollection> {
  /// UUID v4 generado en el teléfono: clave de idempotencia en el backend.
  final String syncUuid;
  final int rutaId;
  final int puntoId;
  final DateTime collectedAt;
  final String? observaciones;
  final int intentos;
  final String? ultimoError;

  /// Usuario que marcó la recolección. Solo se envía con el token de ese
  /// usuario; 0 = fila anterior a este campo (la adopta quien inicie sesión).
  final int userId;

  /// `pendiente` (se reintenta) o `fallida` (rechazada de forma permanente
  /// por el servidor; espera que el chofer la reintente o la descarte).
  final String estado;

  /// Antes de esta hora no se reintenta el envío automático (espera creciente).
  final DateTime? proximoIntento;

  /// Código HTTP del rechazo permanente.
  final int? codigoError;

  /// `recoleccion` o `combustible` (comparten cola, reintentos y dueño).
  final String tipo;

  /// Cuerpo JSON de los registros que no son recolecciones.
  final String? datos;
  const PendingCollection({
    required this.syncUuid,
    required this.rutaId,
    required this.puntoId,
    required this.collectedAt,
    this.observaciones,
    required this.intentos,
    this.ultimoError,
    required this.userId,
    required this.estado,
    this.proximoIntento,
    this.codigoError,
    required this.tipo,
    this.datos,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['sync_uuid'] = Variable<String>(syncUuid);
    map['ruta_id'] = Variable<int>(rutaId);
    map['punto_id'] = Variable<int>(puntoId);
    map['collected_at'] = Variable<DateTime>(collectedAt);
    if (!nullToAbsent || observaciones != null) {
      map['observaciones'] = Variable<String>(observaciones);
    }
    map['intentos'] = Variable<int>(intentos);
    if (!nullToAbsent || ultimoError != null) {
      map['ultimo_error'] = Variable<String>(ultimoError);
    }
    map['user_id'] = Variable<int>(userId);
    map['estado'] = Variable<String>(estado);
    if (!nullToAbsent || proximoIntento != null) {
      map['proximo_intento'] = Variable<DateTime>(proximoIntento);
    }
    if (!nullToAbsent || codigoError != null) {
      map['codigo_error'] = Variable<int>(codigoError);
    }
    map['tipo'] = Variable<String>(tipo);
    if (!nullToAbsent || datos != null) {
      map['datos'] = Variable<String>(datos);
    }
    return map;
  }

  PendingCollectionsOutboxCompanion toCompanion(bool nullToAbsent) {
    return PendingCollectionsOutboxCompanion(
      syncUuid: Value(syncUuid),
      rutaId: Value(rutaId),
      puntoId: Value(puntoId),
      collectedAt: Value(collectedAt),
      observaciones: observaciones == null && nullToAbsent
          ? const Value.absent()
          : Value(observaciones),
      intentos: Value(intentos),
      ultimoError: ultimoError == null && nullToAbsent
          ? const Value.absent()
          : Value(ultimoError),
      userId: Value(userId),
      estado: Value(estado),
      proximoIntento: proximoIntento == null && nullToAbsent
          ? const Value.absent()
          : Value(proximoIntento),
      codigoError: codigoError == null && nullToAbsent
          ? const Value.absent()
          : Value(codigoError),
      tipo: Value(tipo),
      datos: datos == null && nullToAbsent
          ? const Value.absent()
          : Value(datos),
    );
  }

  factory PendingCollection.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PendingCollection(
      syncUuid: serializer.fromJson<String>(json['syncUuid']),
      rutaId: serializer.fromJson<int>(json['rutaId']),
      puntoId: serializer.fromJson<int>(json['puntoId']),
      collectedAt: serializer.fromJson<DateTime>(json['collectedAt']),
      observaciones: serializer.fromJson<String?>(json['observaciones']),
      intentos: serializer.fromJson<int>(json['intentos']),
      ultimoError: serializer.fromJson<String?>(json['ultimoError']),
      userId: serializer.fromJson<int>(json['userId']),
      estado: serializer.fromJson<String>(json['estado']),
      proximoIntento: serializer.fromJson<DateTime?>(json['proximoIntento']),
      codigoError: serializer.fromJson<int?>(json['codigoError']),
      tipo: serializer.fromJson<String>(json['tipo']),
      datos: serializer.fromJson<String?>(json['datos']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'syncUuid': serializer.toJson<String>(syncUuid),
      'rutaId': serializer.toJson<int>(rutaId),
      'puntoId': serializer.toJson<int>(puntoId),
      'collectedAt': serializer.toJson<DateTime>(collectedAt),
      'observaciones': serializer.toJson<String?>(observaciones),
      'intentos': serializer.toJson<int>(intentos),
      'ultimoError': serializer.toJson<String?>(ultimoError),
      'userId': serializer.toJson<int>(userId),
      'estado': serializer.toJson<String>(estado),
      'proximoIntento': serializer.toJson<DateTime?>(proximoIntento),
      'codigoError': serializer.toJson<int?>(codigoError),
      'tipo': serializer.toJson<String>(tipo),
      'datos': serializer.toJson<String?>(datos),
    };
  }

  PendingCollection copyWith({
    String? syncUuid,
    int? rutaId,
    int? puntoId,
    DateTime? collectedAt,
    Value<String?> observaciones = const Value.absent(),
    int? intentos,
    Value<String?> ultimoError = const Value.absent(),
    int? userId,
    String? estado,
    Value<DateTime?> proximoIntento = const Value.absent(),
    Value<int?> codigoError = const Value.absent(),
    String? tipo,
    Value<String?> datos = const Value.absent(),
  }) => PendingCollection(
    syncUuid: syncUuid ?? this.syncUuid,
    rutaId: rutaId ?? this.rutaId,
    puntoId: puntoId ?? this.puntoId,
    collectedAt: collectedAt ?? this.collectedAt,
    observaciones: observaciones.present
        ? observaciones.value
        : this.observaciones,
    intentos: intentos ?? this.intentos,
    ultimoError: ultimoError.present ? ultimoError.value : this.ultimoError,
    userId: userId ?? this.userId,
    estado: estado ?? this.estado,
    proximoIntento: proximoIntento.present
        ? proximoIntento.value
        : this.proximoIntento,
    codigoError: codigoError.present ? codigoError.value : this.codigoError,
    tipo: tipo ?? this.tipo,
    datos: datos.present ? datos.value : this.datos,
  );
  PendingCollection copyWithCompanion(PendingCollectionsOutboxCompanion data) {
    return PendingCollection(
      syncUuid: data.syncUuid.present ? data.syncUuid.value : this.syncUuid,
      rutaId: data.rutaId.present ? data.rutaId.value : this.rutaId,
      puntoId: data.puntoId.present ? data.puntoId.value : this.puntoId,
      collectedAt: data.collectedAt.present
          ? data.collectedAt.value
          : this.collectedAt,
      observaciones: data.observaciones.present
          ? data.observaciones.value
          : this.observaciones,
      intentos: data.intentos.present ? data.intentos.value : this.intentos,
      ultimoError: data.ultimoError.present
          ? data.ultimoError.value
          : this.ultimoError,
      userId: data.userId.present ? data.userId.value : this.userId,
      estado: data.estado.present ? data.estado.value : this.estado,
      proximoIntento: data.proximoIntento.present
          ? data.proximoIntento.value
          : this.proximoIntento,
      codigoError: data.codigoError.present
          ? data.codigoError.value
          : this.codigoError,
      tipo: data.tipo.present ? data.tipo.value : this.tipo,
      datos: data.datos.present ? data.datos.value : this.datos,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PendingCollection(')
          ..write('syncUuid: $syncUuid, ')
          ..write('rutaId: $rutaId, ')
          ..write('puntoId: $puntoId, ')
          ..write('collectedAt: $collectedAt, ')
          ..write('observaciones: $observaciones, ')
          ..write('intentos: $intentos, ')
          ..write('ultimoError: $ultimoError, ')
          ..write('userId: $userId, ')
          ..write('estado: $estado, ')
          ..write('proximoIntento: $proximoIntento, ')
          ..write('codigoError: $codigoError, ')
          ..write('tipo: $tipo, ')
          ..write('datos: $datos')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    syncUuid,
    rutaId,
    puntoId,
    collectedAt,
    observaciones,
    intentos,
    ultimoError,
    userId,
    estado,
    proximoIntento,
    codigoError,
    tipo,
    datos,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PendingCollection &&
          other.syncUuid == this.syncUuid &&
          other.rutaId == this.rutaId &&
          other.puntoId == this.puntoId &&
          other.collectedAt == this.collectedAt &&
          other.observaciones == this.observaciones &&
          other.intentos == this.intentos &&
          other.ultimoError == this.ultimoError &&
          other.userId == this.userId &&
          other.estado == this.estado &&
          other.proximoIntento == this.proximoIntento &&
          other.codigoError == this.codigoError &&
          other.tipo == this.tipo &&
          other.datos == this.datos);
}

class PendingCollectionsOutboxCompanion
    extends UpdateCompanion<PendingCollection> {
  final Value<String> syncUuid;
  final Value<int> rutaId;
  final Value<int> puntoId;
  final Value<DateTime> collectedAt;
  final Value<String?> observaciones;
  final Value<int> intentos;
  final Value<String?> ultimoError;
  final Value<int> userId;
  final Value<String> estado;
  final Value<DateTime?> proximoIntento;
  final Value<int?> codigoError;
  final Value<String> tipo;
  final Value<String?> datos;
  final Value<int> rowid;
  const PendingCollectionsOutboxCompanion({
    this.syncUuid = const Value.absent(),
    this.rutaId = const Value.absent(),
    this.puntoId = const Value.absent(),
    this.collectedAt = const Value.absent(),
    this.observaciones = const Value.absent(),
    this.intentos = const Value.absent(),
    this.ultimoError = const Value.absent(),
    this.userId = const Value.absent(),
    this.estado = const Value.absent(),
    this.proximoIntento = const Value.absent(),
    this.codigoError = const Value.absent(),
    this.tipo = const Value.absent(),
    this.datos = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PendingCollectionsOutboxCompanion.insert({
    required String syncUuid,
    required int rutaId,
    required int puntoId,
    required DateTime collectedAt,
    this.observaciones = const Value.absent(),
    this.intentos = const Value.absent(),
    this.ultimoError = const Value.absent(),
    this.userId = const Value.absent(),
    this.estado = const Value.absent(),
    this.proximoIntento = const Value.absent(),
    this.codigoError = const Value.absent(),
    this.tipo = const Value.absent(),
    this.datos = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : syncUuid = Value(syncUuid),
       rutaId = Value(rutaId),
       puntoId = Value(puntoId),
       collectedAt = Value(collectedAt);
  static Insertable<PendingCollection> custom({
    Expression<String>? syncUuid,
    Expression<int>? rutaId,
    Expression<int>? puntoId,
    Expression<DateTime>? collectedAt,
    Expression<String>? observaciones,
    Expression<int>? intentos,
    Expression<String>? ultimoError,
    Expression<int>? userId,
    Expression<String>? estado,
    Expression<DateTime>? proximoIntento,
    Expression<int>? codigoError,
    Expression<String>? tipo,
    Expression<String>? datos,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (syncUuid != null) 'sync_uuid': syncUuid,
      if (rutaId != null) 'ruta_id': rutaId,
      if (puntoId != null) 'punto_id': puntoId,
      if (collectedAt != null) 'collected_at': collectedAt,
      if (observaciones != null) 'observaciones': observaciones,
      if (intentos != null) 'intentos': intentos,
      if (ultimoError != null) 'ultimo_error': ultimoError,
      if (userId != null) 'user_id': userId,
      if (estado != null) 'estado': estado,
      if (proximoIntento != null) 'proximo_intento': proximoIntento,
      if (codigoError != null) 'codigo_error': codigoError,
      if (tipo != null) 'tipo': tipo,
      if (datos != null) 'datos': datos,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PendingCollectionsOutboxCompanion copyWith({
    Value<String>? syncUuid,
    Value<int>? rutaId,
    Value<int>? puntoId,
    Value<DateTime>? collectedAt,
    Value<String?>? observaciones,
    Value<int>? intentos,
    Value<String?>? ultimoError,
    Value<int>? userId,
    Value<String>? estado,
    Value<DateTime?>? proximoIntento,
    Value<int?>? codigoError,
    Value<String>? tipo,
    Value<String?>? datos,
    Value<int>? rowid,
  }) {
    return PendingCollectionsOutboxCompanion(
      syncUuid: syncUuid ?? this.syncUuid,
      rutaId: rutaId ?? this.rutaId,
      puntoId: puntoId ?? this.puntoId,
      collectedAt: collectedAt ?? this.collectedAt,
      observaciones: observaciones ?? this.observaciones,
      intentos: intentos ?? this.intentos,
      ultimoError: ultimoError ?? this.ultimoError,
      userId: userId ?? this.userId,
      estado: estado ?? this.estado,
      proximoIntento: proximoIntento ?? this.proximoIntento,
      codigoError: codigoError ?? this.codigoError,
      tipo: tipo ?? this.tipo,
      datos: datos ?? this.datos,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (syncUuid.present) {
      map['sync_uuid'] = Variable<String>(syncUuid.value);
    }
    if (rutaId.present) {
      map['ruta_id'] = Variable<int>(rutaId.value);
    }
    if (puntoId.present) {
      map['punto_id'] = Variable<int>(puntoId.value);
    }
    if (collectedAt.present) {
      map['collected_at'] = Variable<DateTime>(collectedAt.value);
    }
    if (observaciones.present) {
      map['observaciones'] = Variable<String>(observaciones.value);
    }
    if (intentos.present) {
      map['intentos'] = Variable<int>(intentos.value);
    }
    if (ultimoError.present) {
      map['ultimo_error'] = Variable<String>(ultimoError.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<int>(userId.value);
    }
    if (estado.present) {
      map['estado'] = Variable<String>(estado.value);
    }
    if (proximoIntento.present) {
      map['proximo_intento'] = Variable<DateTime>(proximoIntento.value);
    }
    if (codigoError.present) {
      map['codigo_error'] = Variable<int>(codigoError.value);
    }
    if (tipo.present) {
      map['tipo'] = Variable<String>(tipo.value);
    }
    if (datos.present) {
      map['datos'] = Variable<String>(datos.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PendingCollectionsOutboxCompanion(')
          ..write('syncUuid: $syncUuid, ')
          ..write('rutaId: $rutaId, ')
          ..write('puntoId: $puntoId, ')
          ..write('collectedAt: $collectedAt, ')
          ..write('observaciones: $observaciones, ')
          ..write('intentos: $intentos, ')
          ..write('ultimoError: $ultimoError, ')
          ..write('userId: $userId, ')
          ..write('estado: $estado, ')
          ..write('proximoIntento: $proximoIntento, ')
          ..write('codigoError: $codigoError, ')
          ..write('tipo: $tipo, ')
          ..write('datos: $datos, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PendingPingsTable extends PendingPings
    with TableInfo<$PendingPingsTable, PendingPing> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PendingPingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _pingUuidMeta = const VerificationMeta(
    'pingUuid',
  );
  @override
  late final GeneratedColumn<String> pingUuid = GeneratedColumn<String>(
    'ping_uuid',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<int> userId = GeneratedColumn<int>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _capturadoEnMeta = const VerificationMeta(
    'capturadoEn',
  );
  @override
  late final GeneratedColumn<DateTime> capturadoEn = GeneratedColumn<DateTime>(
    'capturado_en',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    pingUuid,
    userId,
    capturadoEn,
    payload,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pending_pings';
  @override
  VerificationContext validateIntegrity(
    Insertable<PendingPing> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('ping_uuid')) {
      context.handle(
        _pingUuidMeta,
        pingUuid.isAcceptableOrUnknown(data['ping_uuid']!, _pingUuidMeta),
      );
    } else if (isInserting) {
      context.missing(_pingUuidMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('capturado_en')) {
      context.handle(
        _capturadoEnMeta,
        capturadoEn.isAcceptableOrUnknown(
          data['capturado_en']!,
          _capturadoEnMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_capturadoEnMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {pingUuid};
  @override
  PendingPing map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PendingPing(
      pingUuid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ping_uuid'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}user_id'],
      )!,
      capturadoEn: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}capturado_en'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
    );
  }

  @override
  $PendingPingsTable createAlias(String alias) {
    return $PendingPingsTable(attachedDatabase, alias);
  }
}

class PendingPing extends DataClass implements Insertable<PendingPing> {
  final String pingUuid;

  /// Usuario que las capturó; solo se envían con su sesión.
  final int userId;
  final DateTime capturadoEn;

  /// Cuerpo JSON del ping.
  final String payload;
  const PendingPing({
    required this.pingUuid,
    required this.userId,
    required this.capturadoEn,
    required this.payload,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['ping_uuid'] = Variable<String>(pingUuid);
    map['user_id'] = Variable<int>(userId);
    map['capturado_en'] = Variable<DateTime>(capturadoEn);
    map['payload'] = Variable<String>(payload);
    return map;
  }

  PendingPingsCompanion toCompanion(bool nullToAbsent) {
    return PendingPingsCompanion(
      pingUuid: Value(pingUuid),
      userId: Value(userId),
      capturadoEn: Value(capturadoEn),
      payload: Value(payload),
    );
  }

  factory PendingPing.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PendingPing(
      pingUuid: serializer.fromJson<String>(json['pingUuid']),
      userId: serializer.fromJson<int>(json['userId']),
      capturadoEn: serializer.fromJson<DateTime>(json['capturadoEn']),
      payload: serializer.fromJson<String>(json['payload']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'pingUuid': serializer.toJson<String>(pingUuid),
      'userId': serializer.toJson<int>(userId),
      'capturadoEn': serializer.toJson<DateTime>(capturadoEn),
      'payload': serializer.toJson<String>(payload),
    };
  }

  PendingPing copyWith({
    String? pingUuid,
    int? userId,
    DateTime? capturadoEn,
    String? payload,
  }) => PendingPing(
    pingUuid: pingUuid ?? this.pingUuid,
    userId: userId ?? this.userId,
    capturadoEn: capturadoEn ?? this.capturadoEn,
    payload: payload ?? this.payload,
  );
  PendingPing copyWithCompanion(PendingPingsCompanion data) {
    return PendingPing(
      pingUuid: data.pingUuid.present ? data.pingUuid.value : this.pingUuid,
      userId: data.userId.present ? data.userId.value : this.userId,
      capturadoEn: data.capturadoEn.present
          ? data.capturadoEn.value
          : this.capturadoEn,
      payload: data.payload.present ? data.payload.value : this.payload,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PendingPing(')
          ..write('pingUuid: $pingUuid, ')
          ..write('userId: $userId, ')
          ..write('capturadoEn: $capturadoEn, ')
          ..write('payload: $payload')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(pingUuid, userId, capturadoEn, payload);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PendingPing &&
          other.pingUuid == this.pingUuid &&
          other.userId == this.userId &&
          other.capturadoEn == this.capturadoEn &&
          other.payload == this.payload);
}

class PendingPingsCompanion extends UpdateCompanion<PendingPing> {
  final Value<String> pingUuid;
  final Value<int> userId;
  final Value<DateTime> capturadoEn;
  final Value<String> payload;
  final Value<int> rowid;
  const PendingPingsCompanion({
    this.pingUuid = const Value.absent(),
    this.userId = const Value.absent(),
    this.capturadoEn = const Value.absent(),
    this.payload = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PendingPingsCompanion.insert({
    required String pingUuid,
    required int userId,
    required DateTime capturadoEn,
    required String payload,
    this.rowid = const Value.absent(),
  }) : pingUuid = Value(pingUuid),
       userId = Value(userId),
       capturadoEn = Value(capturadoEn),
       payload = Value(payload);
  static Insertable<PendingPing> custom({
    Expression<String>? pingUuid,
    Expression<int>? userId,
    Expression<DateTime>? capturadoEn,
    Expression<String>? payload,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (pingUuid != null) 'ping_uuid': pingUuid,
      if (userId != null) 'user_id': userId,
      if (capturadoEn != null) 'capturado_en': capturadoEn,
      if (payload != null) 'payload': payload,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PendingPingsCompanion copyWith({
    Value<String>? pingUuid,
    Value<int>? userId,
    Value<DateTime>? capturadoEn,
    Value<String>? payload,
    Value<int>? rowid,
  }) {
    return PendingPingsCompanion(
      pingUuid: pingUuid ?? this.pingUuid,
      userId: userId ?? this.userId,
      capturadoEn: capturadoEn ?? this.capturadoEn,
      payload: payload ?? this.payload,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (pingUuid.present) {
      map['ping_uuid'] = Variable<String>(pingUuid.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<int>(userId.value);
    }
    if (capturadoEn.present) {
      map['capturado_en'] = Variable<DateTime>(capturadoEn.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PendingPingsCompanion(')
          ..write('pingUuid: $pingUuid, ')
          ..write('userId: $userId, ')
          ..write('capturadoEn: $capturadoEn, ')
          ..write('payload: $payload, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $CachedRoutesTable cachedRoutes = $CachedRoutesTable(this);
  late final $PendingCollectionsOutboxTable pendingCollectionsOutbox =
      $PendingCollectionsOutboxTable(this);
  late final $PendingPingsTable pendingPings = $PendingPingsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    cachedRoutes,
    pendingCollectionsOutbox,
    pendingPings,
  ];
}

typedef $$CachedRoutesTableCreateCompanionBuilder =
    CachedRoutesCompanion Function({
      Value<int> rutaId,
      required String fechaProgramada,
      required String payload,
      required DateTime guardadaEn,
    });
typedef $$CachedRoutesTableUpdateCompanionBuilder =
    CachedRoutesCompanion Function({
      Value<int> rutaId,
      Value<String> fechaProgramada,
      Value<String> payload,
      Value<DateTime> guardadaEn,
    });

class $$CachedRoutesTableFilterComposer
    extends Composer<_$AppDatabase, $CachedRoutesTable> {
  $$CachedRoutesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get rutaId => $composableBuilder(
    column: $table.rutaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fechaProgramada => $composableBuilder(
    column: $table.fechaProgramada,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get guardadaEn => $composableBuilder(
    column: $table.guardadaEn,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedRoutesTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedRoutesTable> {
  $$CachedRoutesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get rutaId => $composableBuilder(
    column: $table.rutaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fechaProgramada => $composableBuilder(
    column: $table.fechaProgramada,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get guardadaEn => $composableBuilder(
    column: $table.guardadaEn,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedRoutesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedRoutesTable> {
  $$CachedRoutesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get rutaId =>
      $composableBuilder(column: $table.rutaId, builder: (column) => column);

  GeneratedColumn<String> get fechaProgramada => $composableBuilder(
    column: $table.fechaProgramada,
    builder: (column) => column,
  );

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<DateTime> get guardadaEn => $composableBuilder(
    column: $table.guardadaEn,
    builder: (column) => column,
  );
}

class $$CachedRoutesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedRoutesTable,
          CachedRoute,
          $$CachedRoutesTableFilterComposer,
          $$CachedRoutesTableOrderingComposer,
          $$CachedRoutesTableAnnotationComposer,
          $$CachedRoutesTableCreateCompanionBuilder,
          $$CachedRoutesTableUpdateCompanionBuilder,
          (
            CachedRoute,
            BaseReferences<_$AppDatabase, $CachedRoutesTable, CachedRoute>,
          ),
          CachedRoute,
          PrefetchHooks Function()
        > {
  $$CachedRoutesTableTableManager(_$AppDatabase db, $CachedRoutesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedRoutesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedRoutesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedRoutesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> rutaId = const Value.absent(),
                Value<String> fechaProgramada = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<DateTime> guardadaEn = const Value.absent(),
              }) => CachedRoutesCompanion(
                rutaId: rutaId,
                fechaProgramada: fechaProgramada,
                payload: payload,
                guardadaEn: guardadaEn,
              ),
          createCompanionCallback:
              ({
                Value<int> rutaId = const Value.absent(),
                required String fechaProgramada,
                required String payload,
                required DateTime guardadaEn,
              }) => CachedRoutesCompanion.insert(
                rutaId: rutaId,
                fechaProgramada: fechaProgramada,
                payload: payload,
                guardadaEn: guardadaEn,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedRoutesTable, CachedRoute>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedRoutesTable,
                    CachedRoute
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedRoutesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedRoutesTable,
      CachedRoute,
      $$CachedRoutesTableFilterComposer,
      $$CachedRoutesTableOrderingComposer,
      $$CachedRoutesTableAnnotationComposer,
      $$CachedRoutesTableCreateCompanionBuilder,
      $$CachedRoutesTableUpdateCompanionBuilder,
      (
        CachedRoute,
        BaseReferences<_$AppDatabase, $CachedRoutesTable, CachedRoute>,
      ),
      CachedRoute,
      PrefetchHooks Function()
    >;
typedef $$PendingCollectionsOutboxTableCreateCompanionBuilder =
    PendingCollectionsOutboxCompanion Function({
      required String syncUuid,
      required int rutaId,
      required int puntoId,
      required DateTime collectedAt,
      Value<String?> observaciones,
      Value<int> intentos,
      Value<String?> ultimoError,
      Value<int> userId,
      Value<String> estado,
      Value<DateTime?> proximoIntento,
      Value<int?> codigoError,
      Value<String> tipo,
      Value<String?> datos,
      Value<int> rowid,
    });
typedef $$PendingCollectionsOutboxTableUpdateCompanionBuilder =
    PendingCollectionsOutboxCompanion Function({
      Value<String> syncUuid,
      Value<int> rutaId,
      Value<int> puntoId,
      Value<DateTime> collectedAt,
      Value<String?> observaciones,
      Value<int> intentos,
      Value<String?> ultimoError,
      Value<int> userId,
      Value<String> estado,
      Value<DateTime?> proximoIntento,
      Value<int?> codigoError,
      Value<String> tipo,
      Value<String?> datos,
      Value<int> rowid,
    });

class $$PendingCollectionsOutboxTableFilterComposer
    extends Composer<_$AppDatabase, $PendingCollectionsOutboxTable> {
  $$PendingCollectionsOutboxTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get syncUuid => $composableBuilder(
    column: $table.syncUuid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rutaId => $composableBuilder(
    column: $table.rutaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get puntoId => $composableBuilder(
    column: $table.puntoId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get collectedAt => $composableBuilder(
    column: $table.collectedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get observaciones => $composableBuilder(
    column: $table.observaciones,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get intentos => $composableBuilder(
    column: $table.intentos,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ultimoError => $composableBuilder(
    column: $table.ultimoError,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get estado => $composableBuilder(
    column: $table.estado,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get proximoIntento => $composableBuilder(
    column: $table.proximoIntento,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get codigoError => $composableBuilder(
    column: $table.codigoError,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tipo => $composableBuilder(
    column: $table.tipo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get datos => $composableBuilder(
    column: $table.datos,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PendingCollectionsOutboxTableOrderingComposer
    extends Composer<_$AppDatabase, $PendingCollectionsOutboxTable> {
  $$PendingCollectionsOutboxTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get syncUuid => $composableBuilder(
    column: $table.syncUuid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rutaId => $composableBuilder(
    column: $table.rutaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get puntoId => $composableBuilder(
    column: $table.puntoId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get collectedAt => $composableBuilder(
    column: $table.collectedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get observaciones => $composableBuilder(
    column: $table.observaciones,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get intentos => $composableBuilder(
    column: $table.intentos,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ultimoError => $composableBuilder(
    column: $table.ultimoError,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get estado => $composableBuilder(
    column: $table.estado,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get proximoIntento => $composableBuilder(
    column: $table.proximoIntento,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get codigoError => $composableBuilder(
    column: $table.codigoError,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tipo => $composableBuilder(
    column: $table.tipo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get datos => $composableBuilder(
    column: $table.datos,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PendingCollectionsOutboxTableAnnotationComposer
    extends Composer<_$AppDatabase, $PendingCollectionsOutboxTable> {
  $$PendingCollectionsOutboxTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get syncUuid =>
      $composableBuilder(column: $table.syncUuid, builder: (column) => column);

  GeneratedColumn<int> get rutaId =>
      $composableBuilder(column: $table.rutaId, builder: (column) => column);

  GeneratedColumn<int> get puntoId =>
      $composableBuilder(column: $table.puntoId, builder: (column) => column);

  GeneratedColumn<DateTime> get collectedAt => $composableBuilder(
    column: $table.collectedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get observaciones => $composableBuilder(
    column: $table.observaciones,
    builder: (column) => column,
  );

  GeneratedColumn<int> get intentos =>
      $composableBuilder(column: $table.intentos, builder: (column) => column);

  GeneratedColumn<String> get ultimoError => $composableBuilder(
    column: $table.ultimoError,
    builder: (column) => column,
  );

  GeneratedColumn<int> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get estado =>
      $composableBuilder(column: $table.estado, builder: (column) => column);

  GeneratedColumn<DateTime> get proximoIntento => $composableBuilder(
    column: $table.proximoIntento,
    builder: (column) => column,
  );

  GeneratedColumn<int> get codigoError => $composableBuilder(
    column: $table.codigoError,
    builder: (column) => column,
  );

  GeneratedColumn<String> get tipo =>
      $composableBuilder(column: $table.tipo, builder: (column) => column);

  GeneratedColumn<String> get datos =>
      $composableBuilder(column: $table.datos, builder: (column) => column);
}

class $$PendingCollectionsOutboxTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PendingCollectionsOutboxTable,
          PendingCollection,
          $$PendingCollectionsOutboxTableFilterComposer,
          $$PendingCollectionsOutboxTableOrderingComposer,
          $$PendingCollectionsOutboxTableAnnotationComposer,
          $$PendingCollectionsOutboxTableCreateCompanionBuilder,
          $$PendingCollectionsOutboxTableUpdateCompanionBuilder,
          (
            PendingCollection,
            BaseReferences<
              _$AppDatabase,
              $PendingCollectionsOutboxTable,
              PendingCollection
            >,
          ),
          PendingCollection,
          PrefetchHooks Function()
        > {
  $$PendingCollectionsOutboxTableTableManager(
    _$AppDatabase db,
    $PendingCollectionsOutboxTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PendingCollectionsOutboxTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$PendingCollectionsOutboxTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$PendingCollectionsOutboxTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> syncUuid = const Value.absent(),
                Value<int> rutaId = const Value.absent(),
                Value<int> puntoId = const Value.absent(),
                Value<DateTime> collectedAt = const Value.absent(),
                Value<String?> observaciones = const Value.absent(),
                Value<int> intentos = const Value.absent(),
                Value<String?> ultimoError = const Value.absent(),
                Value<int> userId = const Value.absent(),
                Value<String> estado = const Value.absent(),
                Value<DateTime?> proximoIntento = const Value.absent(),
                Value<int?> codigoError = const Value.absent(),
                Value<String> tipo = const Value.absent(),
                Value<String?> datos = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PendingCollectionsOutboxCompanion(
                syncUuid: syncUuid,
                rutaId: rutaId,
                puntoId: puntoId,
                collectedAt: collectedAt,
                observaciones: observaciones,
                intentos: intentos,
                ultimoError: ultimoError,
                userId: userId,
                estado: estado,
                proximoIntento: proximoIntento,
                codigoError: codigoError,
                tipo: tipo,
                datos: datos,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String syncUuid,
                required int rutaId,
                required int puntoId,
                required DateTime collectedAt,
                Value<String?> observaciones = const Value.absent(),
                Value<int> intentos = const Value.absent(),
                Value<String?> ultimoError = const Value.absent(),
                Value<int> userId = const Value.absent(),
                Value<String> estado = const Value.absent(),
                Value<DateTime?> proximoIntento = const Value.absent(),
                Value<int?> codigoError = const Value.absent(),
                Value<String> tipo = const Value.absent(),
                Value<String?> datos = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PendingCollectionsOutboxCompanion.insert(
                syncUuid: syncUuid,
                rutaId: rutaId,
                puntoId: puntoId,
                collectedAt: collectedAt,
                observaciones: observaciones,
                intentos: intentos,
                ultimoError: ultimoError,
                userId: userId,
                estado: estado,
                proximoIntento: proximoIntento,
                codigoError: codigoError,
                tipo: tipo,
                datos: datos,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $PendingCollectionsOutboxTable,
                    PendingCollection
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $PendingCollectionsOutboxTable,
                    PendingCollection
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PendingCollectionsOutboxTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PendingCollectionsOutboxTable,
      PendingCollection,
      $$PendingCollectionsOutboxTableFilterComposer,
      $$PendingCollectionsOutboxTableOrderingComposer,
      $$PendingCollectionsOutboxTableAnnotationComposer,
      $$PendingCollectionsOutboxTableCreateCompanionBuilder,
      $$PendingCollectionsOutboxTableUpdateCompanionBuilder,
      (
        PendingCollection,
        BaseReferences<
          _$AppDatabase,
          $PendingCollectionsOutboxTable,
          PendingCollection
        >,
      ),
      PendingCollection,
      PrefetchHooks Function()
    >;
typedef $$PendingPingsTableCreateCompanionBuilder =
    PendingPingsCompanion Function({
      required String pingUuid,
      required int userId,
      required DateTime capturadoEn,
      required String payload,
      Value<int> rowid,
    });
typedef $$PendingPingsTableUpdateCompanionBuilder =
    PendingPingsCompanion Function({
      Value<String> pingUuid,
      Value<int> userId,
      Value<DateTime> capturadoEn,
      Value<String> payload,
      Value<int> rowid,
    });

class $$PendingPingsTableFilterComposer
    extends Composer<_$AppDatabase, $PendingPingsTable> {
  $$PendingPingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get pingUuid => $composableBuilder(
    column: $table.pingUuid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get capturadoEn => $composableBuilder(
    column: $table.capturadoEn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PendingPingsTableOrderingComposer
    extends Composer<_$AppDatabase, $PendingPingsTable> {
  $$PendingPingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get pingUuid => $composableBuilder(
    column: $table.pingUuid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get capturadoEn => $composableBuilder(
    column: $table.capturadoEn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PendingPingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PendingPingsTable> {
  $$PendingPingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get pingUuid =>
      $composableBuilder(column: $table.pingUuid, builder: (column) => column);

  GeneratedColumn<int> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<DateTime> get capturadoEn => $composableBuilder(
    column: $table.capturadoEn,
    builder: (column) => column,
  );

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);
}

class $$PendingPingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PendingPingsTable,
          PendingPing,
          $$PendingPingsTableFilterComposer,
          $$PendingPingsTableOrderingComposer,
          $$PendingPingsTableAnnotationComposer,
          $$PendingPingsTableCreateCompanionBuilder,
          $$PendingPingsTableUpdateCompanionBuilder,
          (
            PendingPing,
            BaseReferences<_$AppDatabase, $PendingPingsTable, PendingPing>,
          ),
          PendingPing,
          PrefetchHooks Function()
        > {
  $$PendingPingsTableTableManager(_$AppDatabase db, $PendingPingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PendingPingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PendingPingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PendingPingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> pingUuid = const Value.absent(),
                Value<int> userId = const Value.absent(),
                Value<DateTime> capturadoEn = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PendingPingsCompanion(
                pingUuid: pingUuid,
                userId: userId,
                capturadoEn: capturadoEn,
                payload: payload,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String pingUuid,
                required int userId,
                required DateTime capturadoEn,
                required String payload,
                Value<int> rowid = const Value.absent(),
              }) => PendingPingsCompanion.insert(
                pingUuid: pingUuid,
                userId: userId,
                capturadoEn: capturadoEn,
                payload: payload,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PendingPingsTable, PendingPing>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $PendingPingsTable,
                    PendingPing
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PendingPingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PendingPingsTable,
      PendingPing,
      $$PendingPingsTableFilterComposer,
      $$PendingPingsTableOrderingComposer,
      $$PendingPingsTableAnnotationComposer,
      $$PendingPingsTableCreateCompanionBuilder,
      $$PendingPingsTableUpdateCompanionBuilder,
      (
        PendingPing,
        BaseReferences<_$AppDatabase, $PendingPingsTable, PendingPing>,
      ),
      PendingPing,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$CachedRoutesTableTableManager get cachedRoutes =>
      $$CachedRoutesTableTableManager(_db, _db.cachedRoutes);
  $$PendingCollectionsOutboxTableTableManager get pendingCollectionsOutbox =>
      $$PendingCollectionsOutboxTableTableManager(
        _db,
        _db.pendingCollectionsOutbox,
      );
  $$PendingPingsTableTableManager get pendingPings =>
      $$PendingPingsTableTableManager(_db, _db.pendingPings);
}
