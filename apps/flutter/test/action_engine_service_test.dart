import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';
import 'package:myndo/models/action_draft.dart';
import 'package:myndo/models/classification.dart';
import 'package:myndo/models/entity_node.dart';
import 'package:myndo/models/loom_item.dart';
import 'package:myndo/models/memory_entity_link.dart';
import 'package:myndo/models/memory_item.dart';
import 'package:myndo/services/action_engine_service.dart';
import 'package:myndo/services/memory_service.dart';

void main() {
  late Directory testDirectory;
  late Isar database;
  late MemoryService memoryService;
  late ActionEngineService engine;

  setUpAll(() async {
    final packageConfig = File('.dart_tool/package_config.json');
    final config =
        jsonDecode(await packageConfig.readAsString()) as Map<String, dynamic>;
    final packages = config['packages'] as List<dynamic>;
    final package = packages.cast<Map<String, dynamic>>().singleWhere(
          (entry) => entry['name'] == 'isar_community_flutter_libs',
        );
    final rootUri = package['rootUri'] as String;
    final root = packageConfig.uri.resolve(
      rootUri.endsWith('/') ? rootUri : '$rootUri/',
    );
    await Isar.initializeIsarCore(
      libraries: {
        Abi.current(): root.resolve('windows/libisar.dll').toFilePath()
      },
    );
  });

  setUp(() async {
    testDirectory = await Directory.systemTemp.createTemp('myndo_actions_');
    database = await Isar.open(
      [
        MemoryItemSchema,
        EntityNodeSchema,
        MemoryEntityLinkSchema,
        ActionDraftSchema
      ],
      directory: testDirectory.path,
      name: 'actions_${DateTime.now().microsecondsSinceEpoch}',
    );
    memoryService = MemoryService.forTesting(database);
    engine = ActionEngineService(database);
  });

  tearDown(() async {
    await database.close(deleteFromDisk: true);
    await testDirectory.delete(recursive: true);
  });

  test('pravilno preslika vse klasifikacije', () {
    expect(
        ActionEngineService.actionTypeFor('event'), ActionType.calendarEvent);
    expect(ActionEngineService.actionTypeFor('reminder'), ActionType.reminder);
    expect(ActionEngineService.actionTypeFor('task'), ActionType.task);
    expect(ActionEngineService.actionTypeFor('list'), ActionType.shoppingList);
    for (final type in ['memory', 'preference', 'idea']) {
      expect(ActionEngineService.actionTypeFor(type), ActionType.none);
    }
  });

  test('ohrani datum, čas, osebe in elemente', () {
    final draft = engine.prepareFromLoomItem(_loom())!;
    expect(draft.date, '2026-08-07');
    expect(draft.time, '15:00');
    expect(draft.people, ['Ana']);
    expect(draft.items, ['mleko', 'kruh']);
    expect(draft.description, 'Izvorno besedilo');
  });

  test('ne ustvari dvojnika za isti spomin in tip', () async {
    final memory = _memory();
    await memoryService.saveMemory(memory);
    final first = await engine.confirmForMemory(memory);
    final second = await engine.confirmForMemory(memory);
    expect(second!.id, first!.id);
    expect(await database.actionDrafts.count(), 1);
  });

  test('potrdi, prekliče in zaključi dejanje', () async {
    final memory = _memory();
    await memoryService.saveMemory(memory);
    final action = (await engine.confirmForMemory(memory))!;
    expect(action.status, ActionStatus.confirmed);
    await engine.cancel(action.id);
    expect((await database.actionDrafts.get(action.id))!.status,
        ActionStatus.cancelled);
    await engine.confirm(action.id);
    await engine.complete(action.id);
    expect((await database.actionDrafts.get(action.id))!.status,
        ActionStatus.completed);
  });

  test('za spomin brez dejanja vrne null', () {
    final memory = _memory()..type = 'preference';
    expect(engine.prepareFromMemoryItem(memory), isNull);
  });
}

LoomItem _loom() => const LoomItem(
      type: Classification.event,
      title: 'Zobozdravnik',
      originalText: 'Izvorno besedilo',
      date: '2026-08-07',
      time: '15:00',
      items: ['mleko', 'kruh'],
      people: ['Ana'],
      confidence: 0.9,
      needsConfirmation: false,
    );

MemoryItem _memory() => MemoryItem()
  ..title = 'Zobozdravnik'
  ..type = 'event'
  ..date = '2026-08-07'
  ..time = '15:00'
  ..people = ['Ana']
  ..items = ['mleko']
  ..confidence = 0.9;
