import 'package:isar_community/isar.dart';

import 'classification.dart';
import 'loom_item.dart';

part 'memory_item.g.dart';

@collection
class MemoryItem {
  MemoryItem();

  Id id = Isar.autoIncrement;

  late String title;

  late String type;

  String? originalText;

  double confidence = 0;

  bool needsConfirmation = false;

  List<String> people = [];

  String? date;

  String? time;

  String? listName;

  List<String> items = [];

  int importance = 50;

  String? description;

  DateTime createdAt = DateTime.now();

  DateTime updatedAt = DateTime.now();

  bool archived = false;

  @ignore
  Classification get classification => Classification.fromValue(type);

  set classification(Classification value) => type = value.name;

  factory MemoryItem.fromLoomItem(
    LoomItem item, {
    DateTime? timestamp,
  }) {
    final now = timestamp ?? DateTime.now();

    return MemoryItem()
      ..title = item.title
      ..classification = item.type
      ..originalText = item.originalText
      ..confidence = item.confidence
      ..needsConfirmation = item.needsConfirmation
      ..people = List.of(item.people)
      ..date = item.date
      ..time = item.time
      ..listName = item.listName
      ..items = List.of(item.items)
      ..createdAt = now
      ..updatedAt = now;
  }
}
