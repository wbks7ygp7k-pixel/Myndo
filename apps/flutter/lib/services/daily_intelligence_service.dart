import '../models/action_draft.dart';
import '../models/daily_brief.dart';
import '../models/loom_item.dart';
import '../models/memory_item.dart';
import '../models/reasoning_insight.dart';
import 'action_engine_service.dart';
import 'memory_reasoning_service.dart';
import 'memory_service.dart';

class DailyIntelligenceService {
  DailyIntelligenceService({
    required this.memoryService,
    required this.reasoningService,
    ActionEngineService? actionEngine,
  }) : actionEngine =
            actionEngine ?? ActionEngineService(memoryService.database);

  final MemoryService memoryService;
  final MemoryReasoningService reasoningService;
  final ActionEngineService actionEngine;

  Future<DailyBrief> buildBrief({DateTime? now}) async {
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);
    final memories = await memoryService.getAllMemories();

    final todayEvents = <MemoryItem>[];
    final todayTasks = <MemoryItem>[];
    final shoppingItems = <MemoryItem>[];
    final upcomingEvents = <MemoryItem>[];
    final overdueItems = <MemoryItem>[];

    for (final memory in memories.where((memory) => !memory.archived)) {
      final date = _parseDate(memory.date);
      if (memory.type == 'event' && date == today) {
        todayEvents.add(memory);
      } else if (memory.type == 'event' &&
          date != null &&
          date.isAfter(today)) {
        upcomingEvents.add(memory);
      }

      final isTask = memory.type == 'task' || memory.type == 'reminder';
      if (isTask && date == today) todayTasks.add(memory);
      if (isTask && date != null && date.isBefore(today)) {
        overdueItems.add(memory);
      }
      if (_isShopping(memory)) shoppingItems.add(memory);
    }

    _sortByTime(todayEvents);
    _sortByTime(todayTasks);
    _sortByTime(overdueItems);
    upcomingEvents.sort((a, b) {
      final date = (a.date ?? '').compareTo(b.date ?? '');
      return date != 0 ? date : (a.time ?? '').compareTo(b.time ?? '');
    });
    shoppingItems.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

    final reasoningHighlights = await _reasoningHighlights([
      ...todayEvents,
      ...overdueItems,
      ...todayTasks,
      ...upcomingEvents,
    ]);
    final shownMemoryIds = {
      ...todayEvents.map((item) => item.id),
      ...todayTasks.map((item) => item.id),
      ...shoppingItems.map((item) => item.id),
      ...upcomingEvents.map((item) => item.id),
      ...overdueItems.map((item) => item.id),
    };
    final openActions = (await actionEngine.getAll()).where((action) {
      return action.status == ActionStatus.confirmed &&
          !shownMemoryIds.contains(action.sourceMemoryId);
    }).toList();

    return DailyBrief(
      todayEvents: todayEvents,
      todayTasks: todayTasks,
      shoppingItems: shoppingItems,
      reasoningHighlights: reasoningHighlights,
      upcomingEvents: upcomingEvents,
      overdueItems: overdueItems,
      openActions: openActions,
    );
  }

  Future<List<ReasoningInsight>> _reasoningHighlights(
    List<MemoryItem> focusMemories,
  ) async {
    final highlights = <ReasoningInsight>[];
    final seenSources = <int>{};
    for (final memory in focusMemories) {
      if (memory.people.isEmpty) continue;
      final insights = await reasoningService.insightsFor(
        _asLoomItem(memory),
        currentMemoryId: memory.id,
      );
      for (final insight in insights) {
        if (insight.type == ReasoningInsightType.potentialDuplicate) continue;
        if (seenSources.add(insight.sourceMemoryId)) highlights.add(insight);
        if (highlights.length == 3) return highlights;
      }
    }
    return highlights;
  }

  static LoomItem _asLoomItem(MemoryItem memory) => LoomItem(
        type: memory.classification,
        title: memory.title,
        originalText: memory.originalText ?? memory.title,
        date: memory.date,
        time: memory.time,
        listName: memory.listName,
        items: memory.items,
        people: memory.people,
        confidence: memory.confidence,
        needsConfirmation: memory.needsConfirmation,
      );

  static DateTime? _parseDate(String? value) {
    final parsed = value == null ? null : DateTime.tryParse(value);
    return parsed == null
        ? null
        : DateTime(parsed.year, parsed.month, parsed.day);
  }

  static bool _isShopping(MemoryItem memory) {
    if (memory.type == 'list' || memory.listName?.trim().isNotEmpty == true) {
      return true;
    }
    final text = [
      memory.title,
      memory.originalText ?? '',
      memory.description ?? '',
      memory.items.join(' '),
    ].join(' ').toLowerCase();
    return text.contains('kupiti') ||
        text.contains('nakup') ||
        text.contains('trgovin');
  }

  static void _sortByTime(List<MemoryItem> memories) {
    memories.sort((a, b) {
      final time = (a.time ?? '99:99').compareTo(b.time ?? '99:99');
      if (time != 0) return time;
      return b.importance.compareTo(a.importance);
    });
  }
}
