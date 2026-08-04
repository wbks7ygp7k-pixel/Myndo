import 'package:isar_community/isar.dart';

part 'entity_node.g.dart';

abstract final class EntityType {
  static const person = 'person';
  static const place = 'place';
  static const organization = 'organization';
  static const topic = 'topic';
}

@collection
class EntityNode {
  Id id = Isar.autoIncrement;

  @Index(
    composite: [CompositeIndex('normalizedName')],
  )
  late String type;

  late String displayName;

  late String normalizedName;

  DateTime createdAt = DateTime.now();

  DateTime updatedAt = DateTime.now();

  int mentionCount = 0;
}
