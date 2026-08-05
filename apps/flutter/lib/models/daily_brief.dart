import 'action_draft.dart';
import 'memory_item.dart';
import 'reasoning_insight.dart';

class DailyBrief {
  const DailyBrief({
    required this.todayEvents,
    required this.todayTasks,
    required this.shoppingItems,
    required this.reasoningHighlights,
    required this.upcomingEvents,
    required this.overdueItems,
    this.openActions = const [],
  });

  final List<MemoryItem> todayEvents;
  final List<MemoryItem> todayTasks;
  final List<MemoryItem> shoppingItems;
  final List<ReasoningInsight> reasoningHighlights;
  final List<MemoryItem> upcomingEvents;
  final List<MemoryItem> overdueItems;
  final List<ActionDraft> openActions;

  bool get isEmpty =>
      todayEvents.isEmpty &&
      todayTasks.isEmpty &&
      shoppingItems.isEmpty &&
      reasoningHighlights.isEmpty &&
      upcomingEvents.isEmpty &&
      overdueItems.isEmpty &&
      openActions.isEmpty;
}
