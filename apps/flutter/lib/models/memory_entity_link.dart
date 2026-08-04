import 'package:isar_community/isar.dart';

part 'memory_entity_link.g.dart';

@collection
class MemoryEntityLink {
  Id id = Isar.autoIncrement;

  @Index(
    composite: [CompositeIndex('entityId')],
  )
  late int memoryId;

  @Index()
  late int entityId;

  late String relation;

  DateTime createdAt = DateTime.now();
}
