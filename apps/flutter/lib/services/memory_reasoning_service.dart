import '../models/loom_item.dart';
import '../models/memory_item.dart';
import '../models/reasoning_insight.dart';
import 'graph_service.dart';

class MemoryReasoningService {
  MemoryReasoningService(this.graphService);

  final GraphService graphService;

  Future<List<ReasoningInsight>> insightsFor(
    LoomItem item, {
    int? currentMemoryId,
  }) async {
    final candidates = <_ReasoningCandidate>[];
    final seenEntities = <int>{};

    for (final person in item.people) {
      final entity = await graphService.findEntity(person);
      if (entity == null || !seenEntities.add(entity.id)) continue;
      final memories = await graphService.memoriesForEntity(
        entity.id,
        excludeMemoryId: currentMemoryId,
      );
      candidates.addAll(
        memories.map(
          (memory) => _ReasoningCandidate(
            memory: memory,
            entityName: entity.displayName,
          ),
        ),
      );
    }

    candidates.sort((a, b) {
      final importance = b.memory.importance.compareTo(a.memory.importance);
      if (importance != 0) return importance;
      return b.memory.updatedAt.compareTo(a.memory.updatedAt);
    });

    final newValues = {
      _normalizeText(item.title),
      _normalizeText(item.originalText),
    }..remove('');
    final seenInformation = <String>{};
    final seenMemoryIds = <int>{};
    final insights = <ReasoningInsight>[];

    for (final candidate in candidates) {
      final memory = candidate.memory;
      if (!seenMemoryIds.add(memory.id)) continue;
      final text = memory.type == ReasoningInsightType.preference
          ? memory.title.trim()
          : memory.originalText?.trim().isNotEmpty == true
              ? memory.originalText!.trim()
              : memory.title.trim();
      final normalizedInformation = _normalizeText(text);
      if (normalizedInformation.isEmpty ||
          !seenInformation.add(normalizedInformation)) {
        continue;
      }

      final storedValues = {
        _normalizeText(memory.title),
        _normalizeText(memory.originalText ?? ''),
      }..remove('');
      final isDuplicate = storedValues.any(newValues.contains);
      final type = isDuplicate
          ? ReasoningInsightType.potentialDuplicate
          : _insightType(memory);
      insights.add(
        ReasoningInsight(
          title: isDuplicate ? 'Podoben spomin že obstaja.' : 'Koristen spomin',
          text: text,
          sourceMemoryId: memory.id,
          entityName: candidate.entityName,
          confidence: memory.confidence.clamp(0, 1).toDouble(),
          type: type,
        ),
      );
      if (insights.length == 3) break;
    }

    return insights;
  }

  static String _insightType(MemoryItem memory) {
    if (memory.type == ReasoningInsightType.preference) {
      return ReasoningInsightType.preference;
    }
    if (memory.type == 'reminder' ||
        memory.date?.trim().isNotEmpty == true ||
        memory.time?.trim().isNotEmpty == true) {
      return ReasoningInsightType.reminderContext;
    }
    return ReasoningInsightType.relatedFact;
  }

  static String _normalizeText(String value) => value
      .toLowerCase()
      .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ' ')
      .trim()
      .replaceAll(RegExp(r'\s+'), ' ');
}

class _ReasoningCandidate {
  const _ReasoningCandidate({
    required this.memory,
    required this.entityName,
  });

  final MemoryItem memory;
  final String entityName;
}
