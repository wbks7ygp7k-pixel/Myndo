import 'package:isar_community/isar.dart';

import '../models/action_draft.dart';
import '../models/entity_node.dart';
import '../models/memory_entity_link.dart';
import '../models/memory_item.dart';
import '../models/person_profile.dart';
import 'graph_service.dart';

class PersonProfileService {
  PersonProfileService(this.database) : _graph = GraphService(database);

  final Isar database;
  final GraphService _graph;

  Future<PersonProfile> build(EntityNode person) async {
    final memories = await _graph.memoriesForEntity(person.id);
    memories.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final preferenceCandidates = memories
        .where(
            (memory) => memory.type == 'preference' || memory.type == 'memory')
        .toList(growable: false)
      ..sort(_importanceThenFreshness);
    final eventCandidates = memories
        .where((memory) => memory.type == 'event')
        .toList(growable: false)
      ..sort(_eventPriority);
    final uniquePreferences =
        _deduplicate(preferenceCandidates, person.displayName);
    final uniqueEvents = _deduplicate(eventCandidates, person.displayName);
    final actions = await database.actionDrafts.where().findAll();
    final memoryIds = memories.map((memory) => memory.id).toSet();
    final openActions = actions
        .where((action) =>
            memoryIds.contains(action.sourceMemoryId) &&
            action.status != ActionStatus.completed &&
            action.status != ActionStatus.cancelled)
        .toList(growable: false)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final currentKnowledge = <PersonKnowledge>[];
    final representedMemoryIds = <int>{};
    if (uniquePreferences.isNotEmpty) {
      final preference = uniquePreferences.first;
      representedMemoryIds.add(preference.id);
      currentKnowledge.add(PersonKnowledge(
        text: _preferenceText(preference, person.displayName),
        type: PersonKnowledgeType.preference,
        sourceMemoryId: preference.id,
      ));
    }
    if (uniqueEvents.isNotEmpty) {
      final event = uniqueEvents.first;
      representedMemoryIds.add(event.id);
      currentKnowledge.add(PersonKnowledge(
        text: _eventText(event),
        type: PersonKnowledgeType.event,
        sourceMemoryId: event.id,
      ));
    }
    if (openActions.isNotEmpty) {
      final action = openActions.first;
      representedMemoryIds.add(action.sourceMemoryId);
      currentKnowledge.add(PersonKnowledge(
        text: _sentence(action.title),
        type: PersonKnowledgeType.action,
        sourceMemoryId: action.sourceMemoryId,
        sourceActionId: action.id,
      ));
    }

    final preferences = uniquePreferences
        .where((memory) => !representedMemoryIds.contains(memory.id))
        .toList(growable: false);
    final events = uniqueEvents
        .where((memory) => !representedMemoryIds.contains(memory.id))
        .toList(growable: false);
    final allPresentedIds = <int>{
      ...representedMemoryIds,
      ...preferenceCandidates.map((memory) => memory.id),
      ...eventCandidates.map((memory) => memory.id),
      ...openActions.map((action) => action.sourceMemoryId),
    };
    final recentMemories = memories
        .where((memory) => !allPresentedIds.contains(memory.id))
        .take(5)
        .toList(growable: false);
    final remainingOpenActions = openActions
        .skip(currentKnowledge
                .any((item) => item.type == PersonKnowledgeType.action)
            ? 1
            : 0)
        .toList(growable: false);

    return PersonProfile(
      person: person,
      memories: List.unmodifiable(memories),
      firstMentioned: memories.isEmpty ? null : memories.last.createdAt,
      lastMentioned: memories.isEmpty ? null : memories.first.createdAt,
      importance: relationshipStrength(memories.length),
      currentKnowledge: currentKnowledge.take(3).toList(growable: false),
      preferences: preferences,
      events: events,
      openActions: remainingOpenActions,
      relatedPeople: await _relatedPeople(person, memories),
      recentMemories: recentMemories,
    );
  }

  Future<List<EntityNode>> searchPeople(String query) async {
    final normalized = GraphService.normalizeName(query);
    if (normalized.isEmpty) return [];
    final people = await database.entityNodes
        .filter()
        .typeEqualTo(EntityType.person)
        .findAll();
    final queryWords = normalized.split(' ').toSet();
    final matches = people.where((person) {
      final name = person.normalizedName;
      return name == normalized ||
          name.contains(normalized) ||
          queryWords.contains(name);
    }).toList()
      ..sort((a, b) {
        final exactA = a.normalizedName == normalized ? 1 : 0;
        final exactB = b.normalizedName == normalized ? 1 : 0;
        final exact = exactB.compareTo(exactA);
        return exact != 0 ? exact : b.mentionCount.compareTo(a.mentionCount);
      });
    return matches;
  }

  Future<int> maximumPersonMentionCount() async {
    final people = await database.entityNodes
        .filter()
        .typeEqualTo(EntityType.person)
        .findAll();
    return people.fold<int>(
      0,
      (maximum, person) =>
          person.mentionCount > maximum ? person.mentionCount : maximum,
    );
  }

  static int relationshipStrength(int memoryCount) {
    if (memoryCount >= 10) return 5;
    if (memoryCount >= 7) return 4;
    if (memoryCount >= 4) return 3;
    if (memoryCount >= 2) return 2;
    return 1;
  }

  static int _importanceThenFreshness(MemoryItem a, MemoryItem b) {
    final importance = b.importance.compareTo(a.importance);
    return importance != 0 ? importance : b.createdAt.compareTo(a.createdAt);
  }

  static int _eventPriority(MemoryItem a, MemoryItem b) {
    final dated = (b.date?.isNotEmpty == true ? 1 : 0)
        .compareTo(a.date?.isNotEmpty == true ? 1 : 0);
    return dated != 0 ? dated : _importanceThenFreshness(a, b);
  }

  static String normalizeInformation(String value, {String? personName}) {
    var normalized = value.toLowerCase();
    const replacements = {'č': 'c', 'š': 's', 'ž': 'z'};
    for (final entry in replacements.entries) {
      normalized = normalized.replaceAll(entry.key, entry.value);
    }
    normalized = normalized
        .replaceFirst(RegExp(r'^\s*zapomni\s+si\s*,?\s*da\s+'), '')
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final ignored = <String>{'ima', 'da', 'barvo'};
    if (personName != null) {
      ignored.add(GraphService.normalizeName(personName)
          .replaceAll('č', 'c')
          .replaceAll('š', 's')
          .replaceAll('ž', 'z'));
    }
    return normalized
        .split(' ')
        .where((word) => word.isNotEmpty && !ignored.contains(word))
        .join(' ');
  }

  static List<MemoryItem> _deduplicate(
    List<MemoryItem> memories,
    String personName,
  ) {
    final unique = <MemoryItem>[];
    for (final candidate in memories) {
      final text = candidate.originalText?.isNotEmpty == true
          ? candidate.originalText!
          : candidate.title;
      final normalized = normalizeInformation(text, personName: personName);
      final duplicate = unique.any((existing) {
        final existingText = existing.originalText?.isNotEmpty == true
            ? existing.originalText!
            : existing.title;
        return _isSimilar(
          normalized,
          normalizeInformation(existingText, personName: personName),
        );
      });
      if (!duplicate) unique.add(candidate);
    }
    return unique;
  }

  static bool _isSimilar(String first, String second) {
    if (first == second) return true;
    if (first.isEmpty || second.isEmpty) return false;
    final firstWords = first.split(' ').toSet();
    final secondWords = second.split(' ').toSet();
    final overlap = firstWords.intersection(secondWords).length;
    final smaller = firstWords.length < secondWords.length
        ? firstWords.length
        : secondWords.length;
    return smaller > 0 && overlap / smaller >= 0.75;
  }

  static String _preferenceText(MemoryItem memory, String personName) {
    var text = memory.title.trim();
    if (text.split(RegExp(r'\s+')).length < 3 &&
        memory.originalText?.isNotEmpty == true) {
      text = memory.originalText!.trim();
    }
    text = text.replaceFirst(
      RegExp(r'^zapomni\s+si\s*,?\s*da\s+', caseSensitive: false),
      '',
    );
    final escapedName = RegExp.escape(personName);
    final direct =
        RegExp('^$escapedName ima (.+)', caseSensitive: false).firstMatch(text);
    final inverted =
        RegExp('^ima $escapedName (.+)', caseSensitive: false).firstMatch(text);
    final detail = direct?.group(1) ?? inverted?.group(1);
    if (detail != null) {
      if (detail.toLowerCase().startsWith('rada ')) {
        text = 'Rada ima ${detail.substring(5)}';
      } else {
        text = detail;
      }
    }
    return _sentence(text);
  }

  static String _eventText(MemoryItem memory) {
    final title = memory.title.trim();
    if (title.toLowerCase().contains('rojstni') &&
        memory.date?.isNotEmpty == true) {
      return 'Rojstni dan ima ${_humanDate(memory.date!)}.';
    }
    final values = [
      title,
      if (memory.date?.isNotEmpty == true) _humanDate(memory.date!),
      if (memory.time?.isNotEmpty == true) memory.time!,
    ];
    return _sentence(values.join(' '));
  }

  static String _humanDate(String value) {
    final date = DateTime.tryParse(value);
    if (date == null) return value;
    const months = [
      'januarja',
      'februarja',
      'marca',
      'aprila',
      'maja',
      'junija',
      'julija',
      'avgusta',
      'septembra',
      'oktobra',
      'novembra',
      'decembra',
    ];
    return '${date.day}. ${months[date.month - 1]}';
  }

  static String _sentence(String value) {
    final trimmed = value.trim().replaceAll(RegExp(r'[.!?]+$'), '');
    if (trimmed.isEmpty) return trimmed;
    return '${trimmed[0].toUpperCase()}${trimmed.substring(1)}.';
  }

  Future<List<PersonConnection>> _relatedPeople(
    EntityNode person,
    List<MemoryItem> memories,
  ) async {
    final counts = <int, int>{};
    for (final memory in memories) {
      final links = await database.memoryEntityLinks
          .filter()
          .memoryIdEqualTo(memory.id)
          .findAll();
      for (final link in links) {
        if (link.entityId != person.id) {
          counts.update(link.entityId, (count) => count + 1, ifAbsent: () => 1);
        }
      }
    }
    final entities = await database.entityNodes.getAll(counts.keys.toList());
    final connections = entities
        .whereType<EntityNode>()
        .where((entity) => entity.type == EntityType.person)
        .map((entity) => PersonConnection(
              person: entity,
              sharedMemories: counts[entity.id]!,
            ))
        .toList()
      ..sort((a, b) => b.sharedMemories.compareTo(a.sharedMemories));
    return connections;
  }
}
