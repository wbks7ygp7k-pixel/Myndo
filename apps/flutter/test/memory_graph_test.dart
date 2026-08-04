import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';
import 'package:myndo/models/entity_node.dart';
import 'package:myndo/models/memory_entity_link.dart';
import 'package:myndo/models/memory_item.dart';
import 'package:myndo/services/graph_service.dart';
import 'package:myndo/services/memory_service.dart';

void main() {
  late Directory testDirectory;
  late Isar database;
  late MemoryService memoryService;

  setUpAll(() async {
    final packageConfig = File('.dart_tool/package_config.json');
    final config =
        jsonDecode(await packageConfig.readAsString()) as Map<String, dynamic>;
    final packages = config['packages'] as List<dynamic>;
    final isarLibraries = packages.cast<Map<String, dynamic>>().singleWhere(
          (package) => package['name'] == 'isar_community_flutter_libs',
        );
    final rootUri = isarLibraries['rootUri'] as String;
    final packageRoot = packageConfig.uri.resolve(
      rootUri.endsWith('/') ? rootUri : '$rootUri/',
    );
    final libraryPath = packageRoot.resolve('windows/libisar.dll').toFilePath();
    await Isar.initializeIsarCore(
      libraries: {Abi.current(): libraryPath},
    );
  });

  setUp(() async {
    testDirectory = await Directory.systemTemp.createTemp('myndo_graph_test_');
    database = await Isar.open(
      [MemoryItemSchema, EntityNodeSchema, MemoryEntityLinkSchema],
      directory: testDirectory.path,
      name: 'memory_graph_${DateTime.now().microsecondsSinceEpoch}',
    );
    memoryService = MemoryService.forTesting(database);
  });

  tearDown(() async {
    await database.close(deleteFromDisk: true);
    await testDirectory.delete(recursive: true);
  });

  test('normalizacija odstrani odvečne presledke in razliko v velikosti', () {
    expect(GraphService.normalizeName('  ANA   Novak '), 'ana novak');
  });

  test('find-or-create ne podvoji osebe', () async {
    final first = await memoryService.graph.findOrCreateEntity(' Ana ');
    final second = await memoryService.graph.findOrCreateEntity('aNA');

    expect(second.id, first.id);
    expect(await database.entityNodes.count(), 1);
  });

  test('povezave povečajo mentionCount in poiščejo povezane spomine', () async {
    final memories = [
      _memory('Vijolična', 'Zapomni si, da ima Ana rada vijolično.', ['Ana']),
      _memory('Rojstni dan', 'Ana ima rojstni dan v petek.', [' ana ']),
      _memory('Kosilo', 'Z Ano grem naslednji teden na kosilo.', ['ANA']),
    ];
    for (final memory in memories) {
      await memoryService.saveMemory(memory);
    }

    final entities = await database.entityNodes.where().findAll();
    expect(entities, hasLength(1));
    expect(entities.single.displayName, 'Ana');
    expect(entities.single.mentionCount, 3);
    expect(await database.memoryEntityLinks.count(), 3);

    final linkedEntities =
        await memoryService.graph.entitiesForMemory(memories.first.id);
    expect(linkedEntities.single.id, entities.single.id);

    final related =
        await memoryService.graph.relatedMemories(memories.first.id);
    expect(
      related.map((memory) => memory.title).toSet(),
      {'Rojstni dan', 'Kosilo'},
    );
  });

  test('brisanje spomina odstrani povezavo, ne pa uporabljene entitete',
      () async {
    final first = _memory('Prvi', 'Ana je omenjena prvič.', ['Ana']);
    final second = _memory('Drugi', 'Ana je omenjena drugič.', ['Ana']);
    await memoryService.saveMemory(first);
    await memoryService.saveMemory(second);

    await memoryService.deleteMemory(first.id);

    expect(
      await database.memoryEntityLinks
          .filter()
          .memoryIdEqualTo(first.id)
          .count(),
      0,
    );
    final entity = (await database.entityNodes.where().findAll()).single;
    expect(entity.mentionCount, 1);
    expect(await database.memoryItems.get(second.id), isNotNull);
  });
}

MemoryItem _memory(String title, String originalText, List<String> people) {
  return MemoryItem()
    ..title = title
    ..type = 'memory'
    ..originalText = originalText
    ..people = people;
}
