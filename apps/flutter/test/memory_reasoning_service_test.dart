import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';
import 'package:myndo/models/classification.dart';
import 'package:myndo/models/entity_node.dart';
import 'package:myndo/models/loom_item.dart';
import 'package:myndo/models/memory_entity_link.dart';
import 'package:myndo/models/memory_item.dart';
import 'package:myndo/models/reasoning_insight.dart';
import 'package:myndo/services/memory_reasoning_service.dart';
import 'package:myndo/services/memory_service.dart';

void main() {
  late Directory testDirectory;
  late Isar database;
  late MemoryService memoryService;
  late MemoryReasoningService reasoningService;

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
    await Isar.initializeIsarCore(
      libraries: {
        Abi.current(): packageRoot.resolve('windows/libisar.dll').toFilePath(),
      },
    );
  });

  setUp(() async {
    testDirectory = await Directory.systemTemp.createTemp('myndo_reasoning_');
    database = await Isar.open(
      [MemoryItemSchema, EntityNodeSchema, MemoryEntityLinkSchema],
      directory: testDirectory.path,
      name: 'reasoning_${DateTime.now().microsecondsSinceEpoch}',
    );
    memoryService = MemoryService.forTesting(database);
    reasoningService = MemoryReasoningService(memoryService.graph);
  });

  tearDown(() async {
    await database.close(deleteFromDisk: true);
    await testDirectory.delete(recursive: true);
  });

  test('poišče shranjeno preferenco povezane osebe', () async {
    await memoryService.saveMemory(
      _memory(
        title: 'Ana ima rada vijolično',
        originalText: 'Zapomni si, da ima Ana rada vijolično.',
        type: 'preference',
      ),
    );

    final insights = await reasoningService.insightsFor(
      _loom('Kupiti moram darilo za Ano.'),
    );

    expect(insights, hasLength(1));
    expect(insights.single.type, ReasoningInsightType.preference);
    expect(insights.single.text, 'Ana ima rada vijolično');
    expect(insights.single.entityName, 'Ana');
  });

  test('vrne največ tri insight-e po pomembnosti in svežini', () async {
    for (var index = 0; index < 4; index++) {
      await memoryService.saveMemory(
        _memory(
          title: 'Podatek $index',
          originalText: 'Različen podatek $index o Ani.',
          importance: 10 + index,
          updatedAt: DateTime(2026, 8, index + 1),
        ),
      );
    }

    final insights = await reasoningService.insightsFor(
      _loom('Pripravi načrt za Ano.'),
    );

    expect(insights, hasLength(3));
    expect(insights.map((insight) => insight.text), [
      'Različen podatek 3 o Ani.',
      'Različen podatek 2 o Ani.',
      'Različen podatek 1 o Ani.',
    ]);
  });

  test('ne podvoji enake shranjene informacije', () async {
    await memoryService.saveMemory(
      _memory(title: 'Prvi', originalText: 'Ana ima rada čaj.'),
    );
    await memoryService.saveMemory(
      _memory(title: 'Drugi', originalText: 'Ana ima rada čaj.'),
    );

    final insights = await reasoningService.insightsFor(
      _loom('Pripravi nekaj za Ano.'),
    );

    expect(insights, hasLength(1));
  });

  test('izloči trenutni zapis', () async {
    final current = _memory(
      title: 'Trenutni',
      originalText: 'Trenutni podatek o Ani.',
    );
    await memoryService.saveMemory(current);

    final insights = await reasoningService.insightsFor(
      _loom('Pripravi nekaj za Ano.'),
      currentMemoryId: current.id,
    );

    expect(insights, isEmpty);
  });

  test('zazna možni dvojnik iste osebe', () async {
    await memoryService.saveMemory(
      _memory(
        title: 'Ana ima rada vijolično',
        originalText: 'Zapomni si, da ima Ana rada vijolično.',
        type: 'preference',
      ),
    );

    final insights = await reasoningService.insightsFor(
      _loom(
        'Ana ima rada vijolično.',
        title: 'Ana ima rada vijolično',
      ),
    );

    expect(insights.single.type, ReasoningInsightType.potentialDuplicate);
    expect(insights.single.title, 'Podoben spomin že obstaja.');
  });

  test('vrne prazen rezultat brez povezane osebe', () async {
    await memoryService.saveMemory(
      _memory(title: 'Ana', originalText: 'Podatek o Ani.'),
    );

    expect(
      await reasoningService.insightsFor(
        _loom('Kupiti moram mleko.', people: const []),
      ),
      isEmpty,
    );
  });
}

MemoryItem _memory({
  required String title,
  required String originalText,
  String type = 'memory',
  int importance = 50,
  DateTime? updatedAt,
}) {
  return MemoryItem()
    ..title = title
    ..type = type
    ..originalText = originalText
    ..people = ['Ana']
    ..confidence = 0.9
    ..importance = importance
    ..updatedAt = updatedAt ?? DateTime.now();
}

LoomItem _loom(
  String originalText, {
  String title = 'Novo za Ano',
  List<String> people = const ['Ana'],
}) {
  return LoomItem(
    type: Classification.task,
    title: title,
    originalText: originalText,
    items: const [],
    people: people,
    confidence: 0.9,
    needsConfirmation: false,
  );
}
