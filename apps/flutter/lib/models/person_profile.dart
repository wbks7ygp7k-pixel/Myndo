import 'action_draft.dart';
import 'entity_node.dart';
import 'memory_item.dart';

class PersonConnection {
  const PersonConnection({required this.person, required this.sharedMemories});

  final EntityNode person;
  final int sharedMemories;
}

abstract final class PersonKnowledgeType {
  static const preference = 'preference';
  static const event = 'event';
  static const action = 'action';
}

class PersonKnowledge {
  const PersonKnowledge({
    required this.text,
    required this.type,
    this.sourceMemoryId,
    this.sourceActionId,
  });

  final String text;
  final String type;
  final int? sourceMemoryId;
  final int? sourceActionId;
}

class PersonProfile {
  const PersonProfile({
    required this.person,
    required this.memories,
    required this.firstMentioned,
    required this.lastMentioned,
    required this.importance,
    required this.currentKnowledge,
    required this.preferences,
    required this.events,
    required this.openActions,
    required this.relatedPeople,
    required this.recentMemories,
  });

  final EntityNode person;
  final List<MemoryItem> memories;
  final DateTime? firstMentioned;
  final DateTime? lastMentioned;
  final int importance;
  final List<PersonKnowledge> currentKnowledge;
  final List<MemoryItem> preferences;
  final List<MemoryItem> events;
  final List<ActionDraft> openActions;
  final List<PersonConnection> relatedPeople;
  final List<MemoryItem> recentMemories;

  String get name => person.displayName;
  int get memoryCount => memories.length;
  int get relationshipStrength => importance.clamp(1, 5);
}
