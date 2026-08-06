import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';
import 'package:myndo/models/action_draft.dart';
import 'package:myndo/models/entity_node.dart';
import 'package:myndo/models/memory_entity_link.dart';
import 'package:myndo/models/memory_item.dart';
import 'package:myndo/services/action_engine_service.dart';
import 'package:myndo/services/memory_service.dart';
import 'package:myndo/services/person_profile_service.dart';

void main() {
  late Directory testDirectory;
  late Isar database;
  late MemoryService memoryService;
  late PersonProfileService profiles;

  setUpAll(() async {
    final packageConfig = File('.dart_tool/package_config.json');
    final config =
        jsonDecode(await packageConfig.readAsString()) as Map<String, dynamic>;
    final package = (config['packages'] as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .singleWhere((entry) => entry['name'] == 'isar_community_flutter_libs');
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
    testDirectory = await Directory.systemTemp.createTemp('myndo_people_');
    database = await Isar.open(
      [
        MemoryItemSchema,
        EntityNodeSchema,
        MemoryEntityLinkSchema,
        ActionDraftSchema,
      ],
      directory: testDirectory.path,
      name: 'people_${DateTime.now().microsecondsSinceEpoch}',
    );
    memoryService = MemoryService.forTesting(database);
    profiles = PersonProfileService(database);
  });

  tearDown(() async {
    await database.close(deleteFromDisk: true);
    await testDirectory.delete(recursive: true);
  });

  test('profil izračuna preference, dogodke, povezane osebe in datume',
      () async {
    final first = _memory('Vijolična', 'preference', ['Ana'], 1);
    final shared = _memory('Kosilo', 'event', ['Ana', 'Bojan'], 2);
    await memoryService.saveMemory(first);
    await memoryService.saveMemory(shared);

    final ana = (await memoryService.graph.findEntity('Ana'))!;
    final profile = await profiles.build(ana);

    expect(profile.name, 'Ana');
    expect(profile.memoryCount, 2);
    expect(profile.currentKnowledge, hasLength(2));
    expect(profile.currentKnowledge.map((item) => item.type), [
      'preference',
      'event',
    ]);
    expect(profile.currentKnowledge.first.text, 'Vijolična.');
    expect(profile.preferences, isEmpty);
    expect(profile.events, isEmpty);
    expect(profile.recentMemories, isEmpty);
    expect(profile.firstMentioned, first.createdAt);
    expect(profile.lastMentioned, shared.createdAt);
    expect(profile.relatedPeople.single.person.displayName, 'Bojan');
    expect(profile.relatedPeople.single.sharedMemories, 1);
  });

  test('profil vrne samo odprta dejanja osebe', () async {
    final memory = _memory('Pokliči Ano', 'task', ['Ana'], 1);
    await memoryService.saveMemory(memory);
    final engine = ActionEngineService(database);
    final open = await engine.confirmForMemory(memory);
    final completedMemory = _memory('Druga naloga', 'task', ['Ana'], 2);
    await memoryService.saveMemory(completedMemory);
    final completed = await engine.confirmForMemory(completedMemory);
    await engine.complete(completed!.id);

    final profile = await profiles.build(
      (await memoryService.graph.findEntity('Ana'))!,
    );
    expect(profile.openActions, isEmpty);
    expect(
      profile.currentKnowledge.single.sourceActionId,
      open!.id,
    );
  });

  test('relationship strength uporablja lokalne pragove', () {
    expect(PersonProfileService.relationshipStrength(1), 1);
    expect(PersonProfileService.relationshipStrength(2), 2);
    expect(PersonProfileService.relationshipStrength(4), 3);
    expect(PersonProfileService.relationshipStrength(7), 4);
    expect(PersonProfileService.relationshipStrength(10), 5);
  });

  test('normalizacija odstrani šumnike, ločila in uvodno frazo', () {
    expect(
      PersonProfileService.normalizeInformation(
        'Zapomni si, da ima Ana rada vijolično barvo!',
        personName: 'Ana',
      ),
      'rada vijolicno',
    );
  });

  test('skoraj enake preference prikaže samo enkrat', () async {
    final first = _memory('Vijolična', 'preference', ['Ana'], 1,
        originalText: 'Ana ima rada vijolično barvo');
    final duplicate = _memory('Vijolična barva', 'preference', ['Ana'], 2,
        originalText: 'Zapomni si, da ima Ana rada vijolično');
    await memoryService.saveMemory(first);
    await memoryService.saveMemory(duplicate);

    final profile = await profiles.build(
      (await memoryService.graph.findEntity('Ana'))!,
    );
    final allPreferenceInformation = [
      ...profile.currentKnowledge.where((item) => item.type == 'preference'),
      ...profile.preferences,
    ];
    expect(allPreferenceInformation, hasLength(1));
    expect(profile.recentMemories, isEmpty);
  });

  test('trenutno znanje ima največ tri elemente in izloči njihove izvore',
      () async {
    final preference = _memory('Vijolična', 'preference', ['Ana'], 1);
    final event = _memory('Rojstni dan', 'event', ['Ana'], 2)
      ..date = '2026-08-07';
    final undatedEvent = _memory('Kosilo', 'event', ['Ana'], 5);
    final task = _memory('Kupi darilo', 'task', ['Ana'], 3);
    final extra = _memory('Spoznala se je z Lariso', 'idea', ['Ana'], 4);
    for (final memory in [preference, event, task, extra, undatedEvent]) {
      await memoryService.saveMemory(memory);
    }
    await ActionEngineService(database).confirmForMemory(task);

    final profile = await profiles.build(
      (await memoryService.graph.findEntity('Ana'))!,
    );
    expect(profile.currentKnowledge, hasLength(3));
    expect(profile.currentKnowledge.map((item) => item.type), [
      'preference',
      'event',
      'action',
    ]);
    expect(profile.currentKnowledge[1].text, 'Rojstni dan ima 7. avgusta.');
    expect(profile.recentMemories.map((memory) => memory.id), [extra.id]);
  });

  test('iskanje oseb vrne natančno ujemanje pred drugimi zadetki', () async {
    final ana = await memoryService.graph.findOrCreateEntity('Ana');
    await memoryService.graph.findOrCreateEntity('Ana Novak');

    final results = await profiles.searchPeople('Ana');
    expect(results.first.id, ana.id);
  });
}

MemoryItem _memory(String title, String type, List<String> people, int day,
        {String? originalText}) =>
    MemoryItem()
      ..title = title
      ..type = type
      ..originalText = originalText ?? title
      ..people = people
      ..createdAt = DateTime(2026, 1, day)
      ..updatedAt = DateTime(2026, 1, day);
