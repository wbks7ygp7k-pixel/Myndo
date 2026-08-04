// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'memory_entity_link.dart';

// **************************************************************************
// IsarCollectionGenerator
// **************************************************************************

// coverage:ignore-file
// ignore_for_file: duplicate_ignore, non_constant_identifier_names, constant_identifier_names, invalid_use_of_protected_member, unnecessary_cast, prefer_const_constructors, lines_longer_than_80_chars, require_trailing_commas, inference_failure_on_function_invocation, unnecessary_parenthesis, unnecessary_raw_strings, unnecessary_null_checks, join_return_with_assignment, prefer_final_locals, avoid_js_rounded_ints, avoid_positional_boolean_parameters, always_specify_types

extension GetMemoryEntityLinkCollection on Isar {
  IsarCollection<MemoryEntityLink> get memoryEntityLinks => this.collection();
}

const MemoryEntityLinkSchema = CollectionSchema(
  name: r'MemoryEntityLink',
  id: 1301928679376979774,
  properties: {
    r'createdAt': PropertySchema(
      id: 0,
      name: r'createdAt',
      type: IsarType.dateTime,
    ),
    r'entityId': PropertySchema(
      id: 1,
      name: r'entityId',
      type: IsarType.long,
    ),
    r'memoryId': PropertySchema(
      id: 2,
      name: r'memoryId',
      type: IsarType.long,
    ),
    r'relation': PropertySchema(
      id: 3,
      name: r'relation',
      type: IsarType.string,
    )
  },
  estimateSize: _memoryEntityLinkEstimateSize,
  serialize: _memoryEntityLinkSerialize,
  deserialize: _memoryEntityLinkDeserialize,
  deserializeProp: _memoryEntityLinkDeserializeProp,
  idName: r'id',
  indexes: {
    r'memoryId_entityId': IndexSchema(
      id: 6452216859556218414,
      name: r'memoryId_entityId',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'memoryId',
          type: IndexType.value,
          caseSensitive: false,
        ),
        IndexPropertySchema(
          name: r'entityId',
          type: IndexType.value,
          caseSensitive: false,
        )
      ],
    ),
    r'entityId': IndexSchema(
      id: 745355021660786263,
      name: r'entityId',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'entityId',
          type: IndexType.value,
          caseSensitive: false,
        )
      ],
    )
  },
  links: {},
  embeddedSchemas: {},
  getId: _memoryEntityLinkGetId,
  getLinks: _memoryEntityLinkGetLinks,
  attach: _memoryEntityLinkAttach,
  version: '3.3.2',
);

int _memoryEntityLinkEstimateSize(
  MemoryEntityLink object,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  var bytesCount = offsets.last;
  bytesCount += 3 + object.relation.length * 3;
  return bytesCount;
}

void _memoryEntityLinkSerialize(
  MemoryEntityLink object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeDateTime(offsets[0], object.createdAt);
  writer.writeLong(offsets[1], object.entityId);
  writer.writeLong(offsets[2], object.memoryId);
  writer.writeString(offsets[3], object.relation);
}

MemoryEntityLink _memoryEntityLinkDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  final object = MemoryEntityLink();
  object.createdAt = reader.readDateTime(offsets[0]);
  object.entityId = reader.readLong(offsets[1]);
  object.id = id;
  object.memoryId = reader.readLong(offsets[2]);
  object.relation = reader.readString(offsets[3]);
  return object;
}

P _memoryEntityLinkDeserializeProp<P>(
  IsarReader reader,
  int propertyId,
  int offset,
  Map<Type, List<int>> allOffsets,
) {
  switch (propertyId) {
    case 0:
      return (reader.readDateTime(offset)) as P;
    case 1:
      return (reader.readLong(offset)) as P;
    case 2:
      return (reader.readLong(offset)) as P;
    case 3:
      return (reader.readString(offset)) as P;
    default:
      throw IsarError('Unknown property with id $propertyId');
  }
}

Id _memoryEntityLinkGetId(MemoryEntityLink object) {
  return object.id;
}

List<IsarLinkBase<dynamic>> _memoryEntityLinkGetLinks(MemoryEntityLink object) {
  return [];
}

void _memoryEntityLinkAttach(
    IsarCollection<dynamic> col, Id id, MemoryEntityLink object) {
  object.id = id;
}

extension MemoryEntityLinkQueryWhereSort
    on QueryBuilder<MemoryEntityLink, MemoryEntityLink, QWhere> {
  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterWhere> anyId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IdWhereClause.any());
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterWhere>
      anyMemoryIdEntityId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        const IndexWhereClause.any(indexName: r'memoryId_entityId'),
      );
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterWhere> anyEntityId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        const IndexWhereClause.any(indexName: r'entityId'),
      );
    });
  }
}

extension MemoryEntityLinkQueryWhere
    on QueryBuilder<MemoryEntityLink, MemoryEntityLink, QWhereClause> {
  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterWhereClause> idEqualTo(
      Id id) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(
        lower: id,
        upper: id,
      ));
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterWhereClause>
      idNotEqualTo(Id id) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IdWhereClause.lessThan(upper: id, includeUpper: false),
            )
            .addWhereClause(
              IdWhereClause.greaterThan(lower: id, includeLower: false),
            );
      } else {
        return query
            .addWhereClause(
              IdWhereClause.greaterThan(lower: id, includeLower: false),
            )
            .addWhereClause(
              IdWhereClause.lessThan(upper: id, includeUpper: false),
            );
      }
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterWhereClause>
      idGreaterThan(Id id, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.greaterThan(lower: id, includeLower: include),
      );
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterWhereClause>
      idLessThan(Id id, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.lessThan(upper: id, includeUpper: include),
      );
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterWhereClause> idBetween(
    Id lowerId,
    Id upperId, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(
        lower: lowerId,
        includeLower: includeLower,
        upper: upperId,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterWhereClause>
      memoryIdEqualToAnyEntityId(int memoryId) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.equalTo(
        indexName: r'memoryId_entityId',
        value: [memoryId],
      ));
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterWhereClause>
      memoryIdNotEqualToAnyEntityId(int memoryId) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'memoryId_entityId',
              lower: [],
              upper: [memoryId],
              includeUpper: false,
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'memoryId_entityId',
              lower: [memoryId],
              includeLower: false,
              upper: [],
            ));
      } else {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'memoryId_entityId',
              lower: [memoryId],
              includeLower: false,
              upper: [],
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'memoryId_entityId',
              lower: [],
              upper: [memoryId],
              includeUpper: false,
            ));
      }
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterWhereClause>
      memoryIdGreaterThanAnyEntityId(
    int memoryId, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.between(
        indexName: r'memoryId_entityId',
        lower: [memoryId],
        includeLower: include,
        upper: [],
      ));
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterWhereClause>
      memoryIdLessThanAnyEntityId(
    int memoryId, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.between(
        indexName: r'memoryId_entityId',
        lower: [],
        upper: [memoryId],
        includeUpper: include,
      ));
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterWhereClause>
      memoryIdBetweenAnyEntityId(
    int lowerMemoryId,
    int upperMemoryId, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.between(
        indexName: r'memoryId_entityId',
        lower: [lowerMemoryId],
        includeLower: includeLower,
        upper: [upperMemoryId],
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterWhereClause>
      memoryIdEntityIdEqualTo(int memoryId, int entityId) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.equalTo(
        indexName: r'memoryId_entityId',
        value: [memoryId, entityId],
      ));
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterWhereClause>
      memoryIdEqualToEntityIdNotEqualTo(int memoryId, int entityId) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'memoryId_entityId',
              lower: [memoryId],
              upper: [memoryId, entityId],
              includeUpper: false,
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'memoryId_entityId',
              lower: [memoryId, entityId],
              includeLower: false,
              upper: [memoryId],
            ));
      } else {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'memoryId_entityId',
              lower: [memoryId, entityId],
              includeLower: false,
              upper: [memoryId],
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'memoryId_entityId',
              lower: [memoryId],
              upper: [memoryId, entityId],
              includeUpper: false,
            ));
      }
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterWhereClause>
      memoryIdEqualToEntityIdGreaterThan(
    int memoryId,
    int entityId, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.between(
        indexName: r'memoryId_entityId',
        lower: [memoryId, entityId],
        includeLower: include,
        upper: [memoryId],
      ));
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterWhereClause>
      memoryIdEqualToEntityIdLessThan(
    int memoryId,
    int entityId, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.between(
        indexName: r'memoryId_entityId',
        lower: [memoryId],
        upper: [memoryId, entityId],
        includeUpper: include,
      ));
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterWhereClause>
      memoryIdEqualToEntityIdBetween(
    int memoryId,
    int lowerEntityId,
    int upperEntityId, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.between(
        indexName: r'memoryId_entityId',
        lower: [memoryId, lowerEntityId],
        includeLower: includeLower,
        upper: [memoryId, upperEntityId],
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterWhereClause>
      entityIdEqualTo(int entityId) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.equalTo(
        indexName: r'entityId',
        value: [entityId],
      ));
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterWhereClause>
      entityIdNotEqualTo(int entityId) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'entityId',
              lower: [],
              upper: [entityId],
              includeUpper: false,
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'entityId',
              lower: [entityId],
              includeLower: false,
              upper: [],
            ));
      } else {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'entityId',
              lower: [entityId],
              includeLower: false,
              upper: [],
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'entityId',
              lower: [],
              upper: [entityId],
              includeUpper: false,
            ));
      }
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterWhereClause>
      entityIdGreaterThan(
    int entityId, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.between(
        indexName: r'entityId',
        lower: [entityId],
        includeLower: include,
        upper: [],
      ));
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterWhereClause>
      entityIdLessThan(
    int entityId, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.between(
        indexName: r'entityId',
        lower: [],
        upper: [entityId],
        includeUpper: include,
      ));
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterWhereClause>
      entityIdBetween(
    int lowerEntityId,
    int upperEntityId, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.between(
        indexName: r'entityId',
        lower: [lowerEntityId],
        includeLower: includeLower,
        upper: [upperEntityId],
        includeUpper: includeUpper,
      ));
    });
  }
}

extension MemoryEntityLinkQueryFilter
    on QueryBuilder<MemoryEntityLink, MemoryEntityLink, QFilterCondition> {
  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterFilterCondition>
      createdAtEqualTo(DateTime value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'createdAt',
        value: value,
      ));
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterFilterCondition>
      createdAtGreaterThan(
    DateTime value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'createdAt',
        value: value,
      ));
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterFilterCondition>
      createdAtLessThan(
    DateTime value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'createdAt',
        value: value,
      ));
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterFilterCondition>
      createdAtBetween(
    DateTime lower,
    DateTime upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'createdAt',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterFilterCondition>
      entityIdEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'entityId',
        value: value,
      ));
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterFilterCondition>
      entityIdGreaterThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'entityId',
        value: value,
      ));
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterFilterCondition>
      entityIdLessThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'entityId',
        value: value,
      ));
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterFilterCondition>
      entityIdBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'entityId',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterFilterCondition>
      idEqualTo(Id value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'id',
        value: value,
      ));
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterFilterCondition>
      idGreaterThan(
    Id value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'id',
        value: value,
      ));
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterFilterCondition>
      idLessThan(
    Id value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'id',
        value: value,
      ));
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterFilterCondition>
      idBetween(
    Id lower,
    Id upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'id',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterFilterCondition>
      memoryIdEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'memoryId',
        value: value,
      ));
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterFilterCondition>
      memoryIdGreaterThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'memoryId',
        value: value,
      ));
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterFilterCondition>
      memoryIdLessThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'memoryId',
        value: value,
      ));
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterFilterCondition>
      memoryIdBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'memoryId',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterFilterCondition>
      relationEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'relation',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterFilterCondition>
      relationGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'relation',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterFilterCondition>
      relationLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'relation',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterFilterCondition>
      relationBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'relation',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterFilterCondition>
      relationStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'relation',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterFilterCondition>
      relationEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'relation',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterFilterCondition>
      relationContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'relation',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterFilterCondition>
      relationMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'relation',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterFilterCondition>
      relationIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'relation',
        value: '',
      ));
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterFilterCondition>
      relationIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'relation',
        value: '',
      ));
    });
  }
}

extension MemoryEntityLinkQueryObject
    on QueryBuilder<MemoryEntityLink, MemoryEntityLink, QFilterCondition> {}

extension MemoryEntityLinkQueryLinks
    on QueryBuilder<MemoryEntityLink, MemoryEntityLink, QFilterCondition> {}

extension MemoryEntityLinkQuerySortBy
    on QueryBuilder<MemoryEntityLink, MemoryEntityLink, QSortBy> {
  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterSortBy>
      sortByCreatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'createdAt', Sort.asc);
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterSortBy>
      sortByCreatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'createdAt', Sort.desc);
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterSortBy>
      sortByEntityId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'entityId', Sort.asc);
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterSortBy>
      sortByEntityIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'entityId', Sort.desc);
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterSortBy>
      sortByMemoryId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'memoryId', Sort.asc);
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterSortBy>
      sortByMemoryIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'memoryId', Sort.desc);
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterSortBy>
      sortByRelation() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'relation', Sort.asc);
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterSortBy>
      sortByRelationDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'relation', Sort.desc);
    });
  }
}

extension MemoryEntityLinkQuerySortThenBy
    on QueryBuilder<MemoryEntityLink, MemoryEntityLink, QSortThenBy> {
  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterSortBy>
      thenByCreatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'createdAt', Sort.asc);
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterSortBy>
      thenByCreatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'createdAt', Sort.desc);
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterSortBy>
      thenByEntityId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'entityId', Sort.asc);
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterSortBy>
      thenByEntityIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'entityId', Sort.desc);
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterSortBy> thenById() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.asc);
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterSortBy>
      thenByIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.desc);
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterSortBy>
      thenByMemoryId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'memoryId', Sort.asc);
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterSortBy>
      thenByMemoryIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'memoryId', Sort.desc);
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterSortBy>
      thenByRelation() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'relation', Sort.asc);
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QAfterSortBy>
      thenByRelationDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'relation', Sort.desc);
    });
  }
}

extension MemoryEntityLinkQueryWhereDistinct
    on QueryBuilder<MemoryEntityLink, MemoryEntityLink, QDistinct> {
  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QDistinct>
      distinctByCreatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'createdAt');
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QDistinct>
      distinctByEntityId() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'entityId');
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QDistinct>
      distinctByMemoryId() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'memoryId');
    });
  }

  QueryBuilder<MemoryEntityLink, MemoryEntityLink, QDistinct>
      distinctByRelation({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'relation', caseSensitive: caseSensitive);
    });
  }
}

extension MemoryEntityLinkQueryProperty
    on QueryBuilder<MemoryEntityLink, MemoryEntityLink, QQueryProperty> {
  QueryBuilder<MemoryEntityLink, int, QQueryOperations> idProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'id');
    });
  }

  QueryBuilder<MemoryEntityLink, DateTime, QQueryOperations>
      createdAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'createdAt');
    });
  }

  QueryBuilder<MemoryEntityLink, int, QQueryOperations> entityIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'entityId');
    });
  }

  QueryBuilder<MemoryEntityLink, int, QQueryOperations> memoryIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'memoryId');
    });
  }

  QueryBuilder<MemoryEntityLink, String, QQueryOperations> relationProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'relation');
    });
  }
}
