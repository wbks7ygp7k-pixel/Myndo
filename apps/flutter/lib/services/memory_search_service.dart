import 'package:isar_community/isar.dart';

import '../models/memory_item.dart';
import '../models/search_result.dart';
import 'graph_service.dart';

class MemorySearchService {
  MemorySearchService(this.graphService);

  final GraphService graphService;

  static const _stopWords = {
    'kaj',
    'sem',
    'si',
    'o',
    'mi',
    'povej',
    'spomni',
    'vem',
    'kateri',
    'katere',
    'kakšni',
    'kaksni',
    'so',
    'je',
    'z',
    's',
    'povezani',
    'povezane',
    'prihajajoči',
    'prihajajoci',
    'moji',
    'moje',
    'osebni',
  };

  static const _intentWords = {
    'dogodek',
    'dogodki',
    'naloga',
    'naloge',
    'nakupi',
    'spomin',
    'spomini',
    'zapomnila',
  };

  static String normalizeQuery(String value) => value
      .toLowerCase()
      .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ' ')
      .trim()
      .replaceAll(RegExp(r'\s+'), ' ');

  static List<String> queryTerms(String query) => normalizeQuery(query)
      .split(' ')
      .where(
        (term) =>
            term.isNotEmpty &&
            !_stopWords.contains(term) &&
            !_intentWords.contains(term),
      )
      .toSet()
      .toList();

  Future<List<SearchResult>> search(
    String query, {
    DateTime? now,
  }) async {
    final normalizedQuery = normalizeQuery(query);
    if (normalizedQuery.isEmpty) return [];

    final terms = queryTerms(query);
    final intendedTypes = _detectTypes(normalizedQuery.split(' ').toSet());
    final memories = await graphService.database.memoryItems.where().findAll();
    final resultsByMemory = <int, SearchResult>{};
    final currentTime = now ?? DateTime.now();

    for (final memory in memories) {
      if (intendedTypes.isNotEmpty && !intendedTypes.contains(memory.type)) {
        continue;
      }
      final entities = await graphService.entitiesForMemory(memory.id);
      final entityNames = entities.map((entity) => entity.displayName).toList();
      final matchedTerms = <String>{};
      final matchedEntities = <String>{};
      var score = 0.0;

      final title = normalizeQuery(memory.title);
      if (title == normalizedQuery) score += 40;
      score += _scoreTerms(terms, title, 12, 6, matchedTerms);
      score += _scoreTerms(
        terms,
        normalizeQuery(memory.originalText ?? ''),
        5,
        2.5,
        matchedTerms,
      );
      score += _scoreTerms(
        terms,
        normalizeQuery(memory.description ?? ''),
        3,
        1.5,
        matchedTerms,
      );
      score += _scoreTerms(
        terms,
        normalizeQuery(memory.items.join(' ')),
        5,
        2.5,
        matchedTerms,
      );
      score += _scoreTerms(
        terms,
        normalizeQuery(memory.listName ?? ''),
        5,
        2.5,
        matchedTerms,
      );
      score += _scoreTerms(
        terms,
        normalizeQuery(memory.people.join(' ')),
        8,
        4,
        matchedTerms,
      );
      score += _scoreTerms(
        terms,
        normalizeQuery(memory.type),
        3,
        1.5,
        matchedTerms,
      );

      for (final entityName in entityNames) {
        final entityTokens = normalizeQuery(entityName).split(' ');
        if (terms.any(
          (term) => entityTokens.any(
            (entityToken) => _entityTokenMatches(term, entityToken),
          ),
        )) {
          score += 14;
          matchedEntities.add(entityName);
        }
      }

      final hasSemanticMatch =
          matchedTerms.isNotEmpty || matchedEntities.isNotEmpty;
      if (!hasSemanticMatch && (terms.isNotEmpty || intendedTypes.isEmpty)) {
        continue;
      }

      if (intendedTypes.contains(memory.type)) score += 6;
      score += memory.importance.clamp(0, 100) / 50;
      final ageDays = currentTime.difference(memory.updatedAt).inDays;
      final nonNegativeAge = ageDays < 0 ? 0 : ageDays;
      score += 2 / (1 + nonNegativeAge / 30);

      resultsByMemory[memory.id] = SearchResult(
        memoryId: memory.id,
        title: memory.title,
        snippet: _snippet(memory),
        type: memory.type,
        score: score,
        matchedTerms: matchedTerms.toList()..sort(),
        matchedEntities: matchedEntities.toList()..sort(),
        date: memory.date,
        time: memory.time,
      );
    }

    final results = resultsByMemory.values.toList()
      ..sort((a, b) {
        final scoreOrder = b.score.compareTo(a.score);
        if (scoreOrder != 0) return scoreOrder;
        return b.memoryId.compareTo(a.memoryId);
      });
    return results.take(20).toList();
  }

  static double _scoreTerms(
    List<String> terms,
    String field,
    double exactWeight,
    double partialWeight,
    Set<String> matchedTerms,
  ) {
    if (field.isEmpty) return 0;
    final fieldTokens = field.split(' ').toSet();
    var score = 0.0;
    for (final term in terms) {
      if (fieldTokens.contains(term)) {
        score += exactWeight;
        matchedTerms.add(term);
      } else if (term.length >= 3 &&
          fieldTokens.any((token) => _partialTokenMatches(term, token))) {
        score += partialWeight;
        matchedTerms.add(term);
      }
    }
    return score;
  }

  static bool _partialTokenMatches(String first, String second) {
    if (first.contains(second) || second.contains(first)) return true;
    final shorterLength =
        first.length < second.length ? first.length : second.length;
    var commonPrefix = 0;
    while (commonPrefix < shorterLength &&
        first[commonPrefix] == second[commonPrefix]) {
      commonPrefix++;
    }
    final requiredPrefix = shorterLength > 6 ? shorterLength - 2 : 4;
    return commonPrefix >= requiredPrefix;
  }

  static bool _entityTokenMatches(String queryToken, String entityToken) {
    if (queryToken == entityToken) return true;
    if (queryToken.length >= 3 &&
        (queryToken.contains(entityToken) ||
            entityToken.contains(queryToken))) {
      return true;
    }
    if (queryToken.length == entityToken.length && queryToken.length >= 3) {
      const vowels = 'aeiou';
      return queryToken.substring(0, queryToken.length - 1) ==
              entityToken.substring(0, entityToken.length - 1) &&
          vowels.contains(queryToken[queryToken.length - 1]) &&
          vowels.contains(entityToken[entityToken.length - 1]);
    }
    return false;
  }

  static Set<String> _detectTypes(Set<String> words) {
    final types = <String>{};
    if (words.contains('dogodek') || words.contains('dogodki')) {
      types.add('event');
    }
    if (words.contains('naloga') ||
        words.contains('naloge') ||
        words.contains('moram')) {
      types.addAll(['task', 'reminder']);
    }
    if (words.contains('nakup') ||
        words.contains('nakupi') ||
        words.contains('kupiti')) {
      types.addAll(['list', 'task']);
    }
    if (words.contains('spomin') ||
        words.contains('spomini') ||
        words.contains('zapomnila')) {
      types.addAll(['memory', 'preference']);
    }
    return types;
  }

  static String _snippet(MemoryItem memory) {
    final source = memory.originalText?.trim().isNotEmpty == true
        ? memory.originalText!.trim()
        : memory.description?.trim().isNotEmpty == true
            ? memory.description!.trim()
            : memory.title;
    return source.length <= 140 ? source : '${source.substring(0, 137)}...';
  }
}
