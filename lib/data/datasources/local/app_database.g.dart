// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $InvestorLocationsTable extends InvestorLocations
    with TableInfo<$InvestorLocationsTable, InvestorLocation> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $InvestorLocationsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _latitudeMeta = const VerificationMeta(
    'latitude',
  );
  @override
  late final GeneratedColumn<double> latitude = GeneratedColumn<double>(
    'latitude',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _longitudeMeta = const VerificationMeta(
    'longitude',
  );
  @override
  late final GeneratedColumn<double> longitude = GeneratedColumn<double>(
    'longitude',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _logoUrlMeta = const VerificationMeta(
    'logoUrl',
  );
  @override
  late final GeneratedColumn<String> logoUrl = GeneratedColumn<String>(
    'logo_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _addressMeta = const VerificationMeta(
    'address',
  );
  @override
  late final GeneratedColumn<String> address = GeneratedColumn<String>(
    'address',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _phoneMeta = const VerificationMeta('phone');
  @override
  late final GeneratedColumn<String> phone = GeneratedColumn<String>(
    'phone',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isInvestorMeta = const VerificationMeta(
    'isInvestor',
  );
  @override
  late final GeneratedColumn<bool> isInvestor = GeneratedColumn<bool>(
    'is_investor',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_investor" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    category,
    latitude,
    longitude,
    logoUrl,
    address,
    phone,
    isInvestor,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'investor_locations';
  @override
  VerificationContext validateIntegrity(
    Insertable<InvestorLocation> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('latitude')) {
      context.handle(
        _latitudeMeta,
        latitude.isAcceptableOrUnknown(data['latitude']!, _latitudeMeta),
      );
    } else if (isInserting) {
      context.missing(_latitudeMeta);
    }
    if (data.containsKey('longitude')) {
      context.handle(
        _longitudeMeta,
        longitude.isAcceptableOrUnknown(data['longitude']!, _longitudeMeta),
      );
    } else if (isInserting) {
      context.missing(_longitudeMeta);
    }
    if (data.containsKey('logo_url')) {
      context.handle(
        _logoUrlMeta,
        logoUrl.isAcceptableOrUnknown(data['logo_url']!, _logoUrlMeta),
      );
    }
    if (data.containsKey('address')) {
      context.handle(
        _addressMeta,
        address.isAcceptableOrUnknown(data['address']!, _addressMeta),
      );
    }
    if (data.containsKey('phone')) {
      context.handle(
        _phoneMeta,
        phone.isAcceptableOrUnknown(data['phone']!, _phoneMeta),
      );
    }
    if (data.containsKey('is_investor')) {
      context.handle(
        _isInvestorMeta,
        isInvestor.isAcceptableOrUnknown(data['is_investor']!, _isInvestorMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  InvestorLocation map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return InvestorLocation(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      latitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}latitude'],
      )!,
      longitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}longitude'],
      )!,
      logoUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}logo_url'],
      ),
      address: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}address'],
      ),
      phone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}phone'],
      ),
      isInvestor: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_investor'],
      )!,
    );
  }

  @override
  $InvestorLocationsTable createAlias(String alias) {
    return $InvestorLocationsTable(attachedDatabase, alias);
  }
}

class InvestorLocation extends DataClass
    implements Insertable<InvestorLocation> {
  final int id;
  final String name;
  final String category;
  final double latitude;
  final double longitude;
  final String? logoUrl;
  final String? address;
  final String? phone;
  final bool isInvestor;
  const InvestorLocation({
    required this.id,
    required this.name,
    required this.category,
    required this.latitude,
    required this.longitude,
    this.logoUrl,
    this.address,
    this.phone,
    required this.isInvestor,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['category'] = Variable<String>(category);
    map['latitude'] = Variable<double>(latitude);
    map['longitude'] = Variable<double>(longitude);
    if (!nullToAbsent || logoUrl != null) {
      map['logo_url'] = Variable<String>(logoUrl);
    }
    if (!nullToAbsent || address != null) {
      map['address'] = Variable<String>(address);
    }
    if (!nullToAbsent || phone != null) {
      map['phone'] = Variable<String>(phone);
    }
    map['is_investor'] = Variable<bool>(isInvestor);
    return map;
  }

  InvestorLocationsCompanion toCompanion(bool nullToAbsent) {
    return InvestorLocationsCompanion(
      id: Value(id),
      name: Value(name),
      category: Value(category),
      latitude: Value(latitude),
      longitude: Value(longitude),
      logoUrl: logoUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(logoUrl),
      address: address == null && nullToAbsent
          ? const Value.absent()
          : Value(address),
      phone: phone == null && nullToAbsent
          ? const Value.absent()
          : Value(phone),
      isInvestor: Value(isInvestor),
    );
  }

  factory InvestorLocation.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return InvestorLocation(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      category: serializer.fromJson<String>(json['category']),
      latitude: serializer.fromJson<double>(json['latitude']),
      longitude: serializer.fromJson<double>(json['longitude']),
      logoUrl: serializer.fromJson<String?>(json['logoUrl']),
      address: serializer.fromJson<String?>(json['address']),
      phone: serializer.fromJson<String?>(json['phone']),
      isInvestor: serializer.fromJson<bool>(json['isInvestor']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'category': serializer.toJson<String>(category),
      'latitude': serializer.toJson<double>(latitude),
      'longitude': serializer.toJson<double>(longitude),
      'logoUrl': serializer.toJson<String?>(logoUrl),
      'address': serializer.toJson<String?>(address),
      'phone': serializer.toJson<String?>(phone),
      'isInvestor': serializer.toJson<bool>(isInvestor),
    };
  }

  InvestorLocation copyWith({
    int? id,
    String? name,
    String? category,
    double? latitude,
    double? longitude,
    Value<String?> logoUrl = const Value.absent(),
    Value<String?> address = const Value.absent(),
    Value<String?> phone = const Value.absent(),
    bool? isInvestor,
  }) => InvestorLocation(
    id: id ?? this.id,
    name: name ?? this.name,
    category: category ?? this.category,
    latitude: latitude ?? this.latitude,
    longitude: longitude ?? this.longitude,
    logoUrl: logoUrl.present ? logoUrl.value : this.logoUrl,
    address: address.present ? address.value : this.address,
    phone: phone.present ? phone.value : this.phone,
    isInvestor: isInvestor ?? this.isInvestor,
  );
  InvestorLocation copyWithCompanion(InvestorLocationsCompanion data) {
    return InvestorLocation(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      category: data.category.present ? data.category.value : this.category,
      latitude: data.latitude.present ? data.latitude.value : this.latitude,
      longitude: data.longitude.present ? data.longitude.value : this.longitude,
      logoUrl: data.logoUrl.present ? data.logoUrl.value : this.logoUrl,
      address: data.address.present ? data.address.value : this.address,
      phone: data.phone.present ? data.phone.value : this.phone,
      isInvestor: data.isInvestor.present
          ? data.isInvestor.value
          : this.isInvestor,
    );
  }

  @override
  String toString() {
    return (StringBuffer('InvestorLocation(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('category: $category, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('logoUrl: $logoUrl, ')
          ..write('address: $address, ')
          ..write('phone: $phone, ')
          ..write('isInvestor: $isInvestor')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    category,
    latitude,
    longitude,
    logoUrl,
    address,
    phone,
    isInvestor,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is InvestorLocation &&
          other.id == this.id &&
          other.name == this.name &&
          other.category == this.category &&
          other.latitude == this.latitude &&
          other.longitude == this.longitude &&
          other.logoUrl == this.logoUrl &&
          other.address == this.address &&
          other.phone == this.phone &&
          other.isInvestor == this.isInvestor);
}

class InvestorLocationsCompanion extends UpdateCompanion<InvestorLocation> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> category;
  final Value<double> latitude;
  final Value<double> longitude;
  final Value<String?> logoUrl;
  final Value<String?> address;
  final Value<String?> phone;
  final Value<bool> isInvestor;
  const InvestorLocationsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.category = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.logoUrl = const Value.absent(),
    this.address = const Value.absent(),
    this.phone = const Value.absent(),
    this.isInvestor = const Value.absent(),
  });
  InvestorLocationsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required String category,
    required double latitude,
    required double longitude,
    this.logoUrl = const Value.absent(),
    this.address = const Value.absent(),
    this.phone = const Value.absent(),
    this.isInvestor = const Value.absent(),
  }) : name = Value(name),
       category = Value(category),
       latitude = Value(latitude),
       longitude = Value(longitude);
  static Insertable<InvestorLocation> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? category,
    Expression<double>? latitude,
    Expression<double>? longitude,
    Expression<String>? logoUrl,
    Expression<String>? address,
    Expression<String>? phone,
    Expression<bool>? isInvestor,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (category != null) 'category': category,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (logoUrl != null) 'logo_url': logoUrl,
      if (address != null) 'address': address,
      if (phone != null) 'phone': phone,
      if (isInvestor != null) 'is_investor': isInvestor,
    });
  }

  InvestorLocationsCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? category,
    Value<double>? latitude,
    Value<double>? longitude,
    Value<String?>? logoUrl,
    Value<String?>? address,
    Value<String?>? phone,
    Value<bool>? isInvestor,
  }) {
    return InvestorLocationsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      logoUrl: logoUrl ?? this.logoUrl,
      address: address ?? this.address,
      phone: phone ?? this.phone,
      isInvestor: isInvestor ?? this.isInvestor,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (latitude.present) {
      map['latitude'] = Variable<double>(latitude.value);
    }
    if (longitude.present) {
      map['longitude'] = Variable<double>(longitude.value);
    }
    if (logoUrl.present) {
      map['logo_url'] = Variable<String>(logoUrl.value);
    }
    if (address.present) {
      map['address'] = Variable<String>(address.value);
    }
    if (phone.present) {
      map['phone'] = Variable<String>(phone.value);
    }
    if (isInvestor.present) {
      map['is_investor'] = Variable<bool>(isInvestor.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('InvestorLocationsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('category: $category, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('logoUrl: $logoUrl, ')
          ..write('address: $address, ')
          ..write('phone: $phone, ')
          ..write('isInvestor: $isInvestor')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $InvestorLocationsTable investorLocations =
      $InvestorLocationsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [investorLocations];
}

typedef $$InvestorLocationsTableCreateCompanionBuilder =
    InvestorLocationsCompanion Function({
      Value<int> id,
      required String name,
      required String category,
      required double latitude,
      required double longitude,
      Value<String?> logoUrl,
      Value<String?> address,
      Value<String?> phone,
      Value<bool> isInvestor,
    });
typedef $$InvestorLocationsTableUpdateCompanionBuilder =
    InvestorLocationsCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<String> category,
      Value<double> latitude,
      Value<double> longitude,
      Value<String?> logoUrl,
      Value<String?> address,
      Value<String?> phone,
      Value<bool> isInvestor,
    });

class $$InvestorLocationsTableFilterComposer
    extends Composer<_$AppDatabase, $InvestorLocationsTable> {
  $$InvestorLocationsTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get logoUrl => $composableBuilder(
    column: $table.logoUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get address => $composableBuilder(
    column: $table.address,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get phone => $composableBuilder(
    column: $table.phone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isInvestor => $composableBuilder(
    column: $table.isInvestor,
    builder: (column) => ColumnFilters(column),
  );
}

class $$InvestorLocationsTableOrderingComposer
    extends Composer<_$AppDatabase, $InvestorLocationsTable> {
  $$InvestorLocationsTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get logoUrl => $composableBuilder(
    column: $table.logoUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get address => $composableBuilder(
    column: $table.address,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get phone => $composableBuilder(
    column: $table.phone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isInvestor => $composableBuilder(
    column: $table.isInvestor,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$InvestorLocationsTableAnnotationComposer
    extends Composer<_$AppDatabase, $InvestorLocationsTable> {
  $$InvestorLocationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<double> get latitude =>
      $composableBuilder(column: $table.latitude, builder: (column) => column);

  GeneratedColumn<double> get longitude =>
      $composableBuilder(column: $table.longitude, builder: (column) => column);

  GeneratedColumn<String> get logoUrl =>
      $composableBuilder(column: $table.logoUrl, builder: (column) => column);

  GeneratedColumn<String> get address =>
      $composableBuilder(column: $table.address, builder: (column) => column);

  GeneratedColumn<String> get phone =>
      $composableBuilder(column: $table.phone, builder: (column) => column);

  GeneratedColumn<bool> get isInvestor => $composableBuilder(
    column: $table.isInvestor,
    builder: (column) => column,
  );
}

class $$InvestorLocationsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $InvestorLocationsTable,
          InvestorLocation,
          $$InvestorLocationsTableFilterComposer,
          $$InvestorLocationsTableOrderingComposer,
          $$InvestorLocationsTableAnnotationComposer,
          $$InvestorLocationsTableCreateCompanionBuilder,
          $$InvestorLocationsTableUpdateCompanionBuilder,
          (
            InvestorLocation,
            BaseReferences<
              _$AppDatabase,
              $InvestorLocationsTable,
              InvestorLocation
            >,
          ),
          InvestorLocation,
          PrefetchHooks Function()
        > {
  $$InvestorLocationsTableTableManager(
    _$AppDatabase db,
    $InvestorLocationsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$InvestorLocationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$InvestorLocationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$InvestorLocationsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<double> latitude = const Value.absent(),
                Value<double> longitude = const Value.absent(),
                Value<String?> logoUrl = const Value.absent(),
                Value<String?> address = const Value.absent(),
                Value<String?> phone = const Value.absent(),
                Value<bool> isInvestor = const Value.absent(),
              }) => InvestorLocationsCompanion(
                id: id,
                name: name,
                category: category,
                latitude: latitude,
                longitude: longitude,
                logoUrl: logoUrl,
                address: address,
                phone: phone,
                isInvestor: isInvestor,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required String category,
                required double latitude,
                required double longitude,
                Value<String?> logoUrl = const Value.absent(),
                Value<String?> address = const Value.absent(),
                Value<String?> phone = const Value.absent(),
                Value<bool> isInvestor = const Value.absent(),
              }) => InvestorLocationsCompanion.insert(
                id: id,
                name: name,
                category: category,
                latitude: latitude,
                longitude: longitude,
                logoUrl: logoUrl,
                address: address,
                phone: phone,
                isInvestor: isInvestor,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$InvestorLocationsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $InvestorLocationsTable,
      InvestorLocation,
      $$InvestorLocationsTableFilterComposer,
      $$InvestorLocationsTableOrderingComposer,
      $$InvestorLocationsTableAnnotationComposer,
      $$InvestorLocationsTableCreateCompanionBuilder,
      $$InvestorLocationsTableUpdateCompanionBuilder,
      (
        InvestorLocation,
        BaseReferences<
          _$AppDatabase,
          $InvestorLocationsTable,
          InvestorLocation
        >,
      ),
      InvestorLocation,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$InvestorLocationsTableTableManager get investorLocations =>
      $$InvestorLocationsTableTableManager(_db, _db.investorLocations);
}
