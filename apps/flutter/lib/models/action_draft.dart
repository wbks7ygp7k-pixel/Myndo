import 'package:isar_community/isar.dart';

part 'action_draft.g.dart';

abstract final class ActionType {
  static const calendarEvent = 'calendar_event';
  static const reminder = 'reminder';
  static const task = 'task';
  static const shoppingList = 'shopping_list';
  static const none = 'none';
}

abstract final class ActionStatus {
  static const draft = 'draft';
  static const confirmed = 'confirmed';
  static const completed = 'completed';
  static const cancelled = 'cancelled';
}

@collection
class ActionDraft {
  ActionDraft();

  Id id = Isar.autoIncrement;

  @Index(composite: [CompositeIndex('actionType')])
  int sourceMemoryId = 0;

  late String actionType;
  late String title;
  String? description;
  String? date;
  String? time;
  List<String> items = [];
  List<String> people = [];
  String status = ActionStatus.draft;
  DateTime createdAt = DateTime.now();
  DateTime updatedAt = DateTime.now();
}
