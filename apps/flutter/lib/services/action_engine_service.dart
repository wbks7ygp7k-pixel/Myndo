import 'package:isar_community/isar.dart';

import '../models/action_draft.dart';
import '../models/loom_item.dart';
import '../models/memory_item.dart';

class ActionEngineService {
  ActionEngineService(this.database);

  final Isar database;

  ActionDraft? prepareFromLoomItem(LoomItem item) {
    final actionType = actionTypeFor(item.type.name);
    if (actionType == ActionType.none) return null;
    return _draft(
      actionType: actionType,
      title: item.title,
      description: item.originalText,
      date: item.date,
      time: item.time,
      items: item.items,
      people: item.people,
    );
  }

  ActionDraft? prepareFromMemoryItem(MemoryItem memory) {
    final actionType = actionTypeFor(memory.type);
    if (actionType == ActionType.none) return null;
    return _draft(
      sourceMemoryId: memory.id,
      actionType: actionType,
      title: memory.title,
      description: memory.description ?? memory.originalText,
      date: memory.date,
      time: memory.time,
      items: memory.items,
      people: memory.people,
    );
  }

  Future<ActionDraft?> confirmForMemory(MemoryItem memory) async {
    final draft = prepareFromMemoryItem(memory);
    if (draft == null) return null;
    return database.writeTxn(() async {
      final existing = await database.actionDrafts
          .filter()
          .sourceMemoryIdEqualTo(memory.id)
          .actionTypeEqualTo(draft.actionType)
          .findFirst();
      if (existing != null) return existing;
      draft.status = ActionStatus.confirmed;
      draft.updatedAt = DateTime.now();
      draft.id = await database.actionDrafts.put(draft);
      return draft;
    });
  }

  Future<List<ActionDraft>> getAll() async {
    final actions = await database.actionDrafts.where().findAll();
    actions.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return actions;
  }

  Future<void> confirm(int id) => _setStatus(id, ActionStatus.confirmed);
  Future<void> cancel(int id) => _setStatus(id, ActionStatus.cancelled);
  Future<void> complete(int id) => _setStatus(id, ActionStatus.completed);

  Future<void> _setStatus(int id, String status) async {
    await database.writeTxn(() async {
      final action = await database.actionDrafts.get(id);
      if (action == null) return;
      action.status = status;
      action.updatedAt = DateTime.now();
      await database.actionDrafts.put(action);
    });
  }

  static String actionTypeFor(String classification) =>
      switch (classification) {
        'event' => ActionType.calendarEvent,
        'reminder' => ActionType.reminder,
        'task' => ActionType.task,
        'list' => ActionType.shoppingList,
        _ => ActionType.none,
      };

  static ActionDraft _draft({
    int sourceMemoryId = 0,
    required String actionType,
    required String title,
    required String? description,
    required String? date,
    required String? time,
    required List<String> items,
    required List<String> people,
  }) {
    return ActionDraft()
      ..sourceMemoryId = sourceMemoryId
      ..actionType = actionType
      ..title = title
      ..description = description
      ..date = date
      ..time = time
      ..items = List.of(items)
      ..people = List.of(people);
  }
}
