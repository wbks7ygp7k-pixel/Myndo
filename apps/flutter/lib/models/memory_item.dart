import 'package:isar_community/isar.dart';

part 'memory_item.g.dart';

@collection
class MemoryItem {
  Id id = Isar.autoIncrement;

  late String title;

  late String type;

  int importance = 50;

  String? description;

  DateTime createdAt = DateTime.now();

  DateTime updatedAt = DateTime.now();

  bool archived = false;
}