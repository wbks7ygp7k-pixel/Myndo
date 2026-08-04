import 'package:isar_community/isar.dart';

import '../models/entity_node.dart';
import '../models/memory_entity_link.dart';
import '../models/memory_item.dart';

class GraphService {
  GraphService(this.database);

  final Isar database;

  static String normalizeName(String name) =>
      name.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

  Future<EntityNode?> findEntity(
    String name, {
    String type = EntityType.person,
  }) {
    final normalizedName = normalizeName(name);
    return database.entityNodes
        .filter()
        .typeEqualTo(type)
        .normalizedNameEqualTo(normalizedName)
        .findFirst();
  }

  Future<EntityNode> findOrCreateEntity(
    String name, {
    String type = EntityType.person,
  }) async {
    final displayName = name.trim().replaceAll(RegExp(r'\s+'), ' ');
    final normalizedName = normalizeName(name);
    if (normalizedName.isEmpty) {
      throw ArgumentError.value(name, 'name', 'Entity name cannot be empty.');
    }

    return database.writeTxn(
      () => _findOrCreateEntity(
        displayName: displayName,
        normalizedName: normalizedName,
        type: type,
      ),
    );
  }

  Future<EntityNode> _findOrCreateEntity({
    required String displayName,
    required String normalizedName,
    required String type,
  }) async {
    final existing = await database.entityNodes
        .filter()
        .typeEqualTo(type)
        .normalizedNameEqualTo(normalizedName)
        .findFirst();
    if (existing != null) return existing;

    final now = DateTime.now();
    final entity = EntityNode()
      ..type = type
      ..displayName = displayName
      ..normalizedName = normalizedName
      ..createdAt = now
      ..updatedAt = now;
    await database.entityNodes.put(entity);
    return entity;
  }

  Future<void> linkMemoryToEntity(
    int memoryId,
    EntityNode entity, {
    String relation = 'mentions',
  }) async {
    await database.writeTxn(() async {
      final existing = await database.memoryEntityLinks
          .filter()
          .memoryIdEqualTo(memoryId)
          .entityIdEqualTo(entity.id)
          .findFirst();
      if (existing != null) return;

      final link = MemoryEntityLink()
        ..memoryId = memoryId
        ..entityId = entity.id
        ..relation = relation;
      await database.memoryEntityLinks.put(link);
      entity
        ..mentionCount += 1
        ..updatedAt = DateTime.now();
      await database.entityNodes.put(entity);
    });
  }

  Future<void> syncPeopleForMemory(MemoryItem memory) async {
    final desiredPeople = <String, String>{};
    for (final person in memory.people) {
      final displayName = person.trim().replaceAll(RegExp(r'\s+'), ' ');
      final normalized = normalizeName(person);
      if (normalized.isNotEmpty) {
        desiredPeople.putIfAbsent(normalized, () => displayName);
      }
    }

    await database.writeTxn(() async {
      final currentLinks = await database.memoryEntityLinks
          .filter()
          .memoryIdEqualTo(memory.id)
          .findAll();
      final currentEntities = <int, EntityNode>{};
      for (final link in currentLinks) {
        final entity = await database.entityNodes.get(link.entityId);
        if (entity != null) currentEntities[link.entityId] = entity;
      }

      for (final link in currentLinks) {
        final entity = currentEntities[link.entityId];
        if (entity?.type == EntityType.person &&
            !desiredPeople.containsKey(entity!.normalizedName)) {
          await database.memoryEntityLinks.delete(link.id);
          entity
            ..mentionCount =
                entity.mentionCount > 0 ? entity.mentionCount - 1 : 0
            ..updatedAt = DateTime.now();
          await database.entityNodes.put(entity);
          currentEntities.remove(link.entityId);
        }
      }

      final linkedNames = currentEntities.values
          .where((entity) => entity.type == EntityType.person)
          .map((entity) => entity.normalizedName)
          .toSet();
      for (final entry in desiredPeople.entries) {
        if (linkedNames.contains(entry.key)) continue;
        final entity = await _findOrCreateEntity(
          displayName: entry.value,
          normalizedName: entry.key,
          type: EntityType.person,
        );
        final existingLink = await database.memoryEntityLinks
            .filter()
            .memoryIdEqualTo(memory.id)
            .entityIdEqualTo(entity.id)
            .findFirst();
        if (existingLink != null) continue;
        final link = MemoryEntityLink()
          ..memoryId = memory.id
          ..entityId = entity.id
          ..relation = 'mentions';
        await database.memoryEntityLinks.put(link);
        entity
          ..mentionCount += 1
          ..updatedAt = DateTime.now();
        await database.entityNodes.put(entity);
      }
    });
  }

  Future<List<EntityNode>> entitiesForMemory(int memoryId) async {
    final links = await database.memoryEntityLinks
        .filter()
        .memoryIdEqualTo(memoryId)
        .findAll();
    final entities = await database.entityNodes.getAll(
      links.map((link) => link.entityId).toList(),
    );
    return entities.whereType<EntityNode>().toList()
      ..sort((a, b) => a.displayName.compareTo(b.displayName));
  }

  Future<List<MemoryItem>> relatedMemories(int memoryId) async {
    final entities = await entitiesForMemory(memoryId);
    if (entities.isEmpty) return [];

    final relatedIds = <int>{};
    for (final entity in entities) {
      final links = await database.memoryEntityLinks
          .filter()
          .entityIdEqualTo(entity.id)
          .findAll();
      relatedIds.addAll(
        links.map((link) => link.memoryId).where((id) => id != memoryId),
      );
    }
    final memories = await database.memoryItems.getAll(relatedIds.toList());
    return memories.whereType<MemoryItem>().toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<List<MemoryItem>> memoriesForEntity(
    int entityId, {
    int? excludeMemoryId,
  }) async {
    final links = await database.memoryEntityLinks
        .filter()
        .entityIdEqualTo(entityId)
        .findAll();
    final memoryIds = links
        .map((link) => link.memoryId)
        .where((id) => id != excludeMemoryId)
        .toSet()
        .toList();
    final memories = await database.memoryItems.getAll(memoryIds);
    return memories.whereType<MemoryItem>().toList();
  }

  Future<void> removeLinksForMemory(int memoryId) async {
    await database.writeTxn(() async {
      final links = await database.memoryEntityLinks
          .filter()
          .memoryIdEqualTo(memoryId)
          .findAll();
      for (final link in links) {
        final entity = await database.entityNodes.get(link.entityId);
        await database.memoryEntityLinks.delete(link.id);
        if (entity != null) {
          entity
            ..mentionCount =
                entity.mentionCount > 0 ? entity.mentionCount - 1 : 0
            ..updatedAt = DateTime.now();
          await database.entityNodes.put(entity);
        }
      }
    });
  }
}
