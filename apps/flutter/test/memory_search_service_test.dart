import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';
import 'package:myndo/models/entity_node.dart';
import 'package:myndo/models/memory_entity_link.dart';
import 'package:myndo/models/memory_item.dart';
import 'package:myndo/services/memory_search_service.dart';
import 'package:myndo/services/memory_service.dart';

void main() {
  late Directory testDirectory;
  late Isar database;
  late MemoryService memoryService;
  late MemorySearchService searchService;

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
    testDirectory = await Directory.systemTemp.createTemp('myndo_search_');
    database = await Isar.open(
      [MemoryItemSchema, EntityNodeSchema, MemoryEntityLinkSchema],
      directory: testDirectory.path,
      name: 'search_${DateTime.now().microsecondsSinceEpoch}',
    );
    memoryService = MemoryService.forTesting(database);
    searchService = MemorySearchService(memoryService.graph);
  });

  tearDown(() async {
    await database.close(deleteFromDisk: true);
    await testDirectory.delete(recursive: true);
  });

  test('normalizira poizvedbo in odstrani odvečne presledke', () {
    expect(
      MemorySearchService.normalizeQuery('  Kaj   VEM o Ani?! '),
      'kaj vem o ani',
    );
    expect(MemorySearchService.queryTerms('Kaj vem o Ani?'), ['ani']);
  });

  test('ohrani in išče slovenske šumnike', () async {
    await memoryService.saveMemory(
      _memory(title: 'Čaj v Škofji Loki', originalText: 'Kupi čaj.'),
    );

    final results = await searchService.search('čaj');

    expect(results.single.title, 'Čaj v Škofji Loki');
    expect(results.single.matchedTerms, contains('čaj'));
  });

  test('exact title match je uvrščen pred ujemanje v besedilu', () async {
    await memoryService.saveMemory(
      _memory(title: 'Zobozdravnik', originalText: 'Termin v petek.'),
    );
    await memoryService.saveMemory(
      _memory(title: 'Petek', originalText: 'Pokliči zobozdravnika.'),
    );

    final results = await searchService.search('zobozdravnik');

    expect(results, hasLength(2));
    expect(results.first.title, 'Zobozdravnik');
    expect(results.first.score, greaterThan(results.last.score));
  });

  test('partial match najde del besede', () async {
    await memoryService.saveMemory(
      _memory(title: 'Zobozdravnik', originalText: 'Termin.'),
    );

    expect(await searchService.search('zoboz'), hasLength(1));
    expect(
      await searchService.search('Kaj sem si zapomnila o zobozdravniku?'),
      hasLength(1),
    );
  });

  test('entity match prek Memory Grapha razume sklon Ana/Ani', () async {
    await memoryService.saveMemory(
      _memory(
        title: 'Vijolična',
        originalText: 'Ana ima rada vijolično.',
        people: ['Ana'],
      ),
    );
    await memoryService.saveMemory(
      _memory(
        title: 'Kosilo',
        originalText: 'Z Ano grem na kosilo.',
        type: 'event',
        people: ['Ana'],
      ),
    );

    final results = await searchService.search('Kaj vem o Ani?');

    expect(results, hasLength(2));
    expect(
      results.map((result) => result.matchedEntities),
      everyElement(equals(['Ana'])),
    );
  });

  test('namerni filter vrne samo dogodke povezane z Ano', () async {
    await memoryService.saveMemory(
      _memory(
        title: 'Preferenca',
        originalText: 'Ana ima rada vijolično.',
        type: 'preference',
        people: ['Ana'],
      ),
    );
    await memoryService.saveMemory(
      _memory(
        title: 'Kosilo',
        originalText: 'Z Ano grem na kosilo.',
        type: 'event',
        people: ['Ana'],
      ),
    );

    final results = await searchService.search(
      'Kateri dogodki so povezani z Ano?',
    );

    expect(results.single.type, 'event');
    expect(results.single.title, 'Kosilo');
  });

  test('nakupna namera ne vrne nepovezane naloge', () async {
    await memoryService.saveMemory(
      _memory(
        title: 'Mleko',
        originalText: 'Kupiti moram mleko.',
        type: 'task',
      ),
    );
    await memoryService.saveMemory(
      _memory(
        title: 'Pokliči servis',
        originalText: 'Pokliči avtomobilski servis.',
        type: 'task',
      ),
    );

    final results = await searchService.search('Kaj moram kupiti?');

    expect(results.single.title, 'Mleko');
  });

  test('prazna poizvedba vrne prazen rezultat', () async {
    await memoryService.saveMemory(
      _memory(title: 'Test', originalText: 'Testni zapis.'),
    );
    expect(await searchService.search('   '), isEmpty);
  });

  test('rezultati so brez dvojnikov', () async {
    final memory = _memory(
      title: 'Ana Ana',
      originalText: 'Ana je omenjena večkrat.',
      people: ['Ana', 'ANA'],
    );
    await memoryService.saveMemory(memory);

    final results = await searchService.search('Ana');

    expect(results, hasLength(1));
    expect(results.single.memoryId, memory.id);
  });

  test('vrne največ 20 rezultatov', () async {
    for (var index = 0; index < 25; index++) {
      await memoryService.saveMemory(
        _memory(
          title: 'Mleko $index',
          originalText: 'Kupiti mleko številka $index.',
          type: 'task',
        ),
      );
    }

    expect(await searchService.search('mleko'), hasLength(20));
  });
}

MemoryItem _memory({
  required String title,
  required String originalText,
  String type = 'memory',
  List<String> people = const [],
}) {
  return MemoryItem()
    ..title = title
    ..type = type
    ..originalText = originalText
    ..people = people
    ..importance = 50
    ..updatedAt = DateTime(2026, 8, 4);
}
