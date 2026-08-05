import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';
import 'package:myndo/models/entity_node.dart';
import 'package:myndo/models/action_draft.dart';
import 'package:myndo/models/memory_entity_link.dart';
import 'package:myndo/models/memory_item.dart';
import 'package:myndo/services/daily_intelligence_service.dart';
import 'package:myndo/services/action_engine_service.dart';
import 'package:myndo/services/memory_reasoning_service.dart';
import 'package:myndo/services/memory_service.dart';

void main() {
  late Directory testDirectory;
  late Isar database;
  late MemoryService memoryService;
  late DailyIntelligenceService dailyService;
  final now = DateTime(2026, 8, 5, 9);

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
    testDirectory = await Directory.systemTemp.createTemp('myndo_daily_');
    database = await Isar.open(
      [
        MemoryItemSchema,
        EntityNodeSchema,
        MemoryEntityLinkSchema,
        ActionDraftSchema,
      ],
      directory: testDirectory.path,
      name: 'daily_${DateTime.now().microsecondsSinceEpoch}',
    );
    memoryService = MemoryService.forTesting(database);
    dailyService = DailyIntelligenceService(
      memoryService: memoryService,
      reasoningService: MemoryReasoningService(memoryService.graph),
    );
  });

  tearDown(() async {
    await database.close(deleteFromDisk: true);
    await testDirectory.delete(recursive: true);
  });

  test('vrne prazen pregled brez podatkov', () async {
    expect((await dailyService.buildBrief(now: now)).isEmpty, isTrue);
  });

  test('razvrsti več današnjih in prihajajočih dogodkov', () async {
    await memoryService.saveMemory(
      _memory('Pozni dogodek',
          type: 'event', date: '2026-08-05', time: '17:00'),
    );
    await memoryService.saveMemory(
      _memory('Zgodnji dogodek',
          type: 'event', date: '2026-08-05', time: '09:00'),
    );
    await memoryService.saveMemory(
      _memory('Jutri', type: 'event', date: '2026-08-06'),
    );

    final brief = await dailyService.buildBrief(now: now);
    expect(brief.todayEvents.map((item) => item.title), [
      'Zgodnji dogodek',
      'Pozni dogodek',
    ]);
    expect(brief.upcomingEvents.single.title, 'Jutri');
  });

  test('prepozna zapadle naloge', () async {
    await memoryService.saveMemory(
      _memory('Oddaj poročilo', type: 'task', date: '2026-08-04'),
    );
    final brief = await dailyService.buildBrief(now: now);
    expect(brief.overdueItems.single.title, 'Oddaj poročilo');
  });

  test('prepozna nakupovalne zapise', () async {
    await memoryService.saveMemory(
      _memory('Kupiti mleko', type: 'task', items: ['mleko']),
    );
    final brief = await dailyService.buildBrief(now: now);
    expect(brief.shoppingItems.single.title, 'Kupiti mleko');
  });

  test('vrne lokalni reasoning za današnji zapis', () async {
    await memoryService.saveMemory(
      _memory(
        'Ana ima rada vijolično',
        type: 'preference',
        originalText: 'Ana ima rada vijolično.',
        people: ['Ana'],
      ),
    );
    await memoryService.saveMemory(
      _memory(
        'Kupiti darilo za Ano',
        type: 'task',
        date: '2026-08-05',
        people: ['Ana'],
      ),
    );

    final brief = await dailyService.buildBrief(now: now);
    expect(brief.reasoningHighlights, isNotEmpty);
    expect(brief.reasoningHighlights.first.text, contains('vijolično'));
  });

  test('vključi potrjeno odprto dejanje brez podvajanja spomina', () async {
    final actionEngine = ActionEngineService(database);
    final memory = _memory('Dogodek brez datuma', type: 'event');
    await memoryService.saveMemory(memory);
    await actionEngine.confirmForMemory(memory);

    var brief = await dailyService.buildBrief(now: now);
    expect(brief.openActions.single.title, 'Dogodek brez datuma');

    final dated = _memory(
      'Današnji dogodek',
      type: 'event',
      date: '2026-08-05',
    );
    await memoryService.saveMemory(dated);
    await actionEngine.confirmForMemory(dated);
    brief = await dailyService.buildBrief(now: now);
    expect(brief.todayEvents.single.title, 'Današnji dogodek');
    expect(
      brief.openActions.where((action) => action.sourceMemoryId == dated.id),
      isEmpty,
    );

    final openAction = brief.openActions.single;
    await actionEngine.cancel(openAction.id);
    brief = await dailyService.buildBrief(now: now);
    expect(brief.openActions, isEmpty);

    final completedMemory = _memory('Zaključen opomnik', type: 'reminder');
    await memoryService.saveMemory(completedMemory);
    final completedAction =
        (await actionEngine.confirmForMemory(completedMemory))!;
    await actionEngine.complete(completedAction.id);
    brief = await dailyService.buildBrief(now: now);
    expect(brief.openActions, isEmpty);
  });
}

MemoryItem _memory(
  String title, {
  required String type,
  String? date,
  String? time,
  String? originalText,
  List<String> people = const [],
  List<String> items = const [],
}) {
  return MemoryItem()
    ..title = title
    ..type = type
    ..originalText = originalText ?? title
    ..date = date
    ..time = time
    ..people = people
    ..items = items
    ..confidence = 0.9;
}
