abstract final class ReasoningInsightType {
  static const preference = 'preference';
  static const reminderContext = 'reminder_context';
  static const relatedFact = 'related_fact';
  static const potentialDuplicate = 'potential_duplicate';
}

class ReasoningInsight {
  const ReasoningInsight({
    required this.title,
    required this.text,
    required this.sourceMemoryId,
    required this.entityName,
    required this.confidence,
    required this.type,
  });

  final String title;
  final String text;
  final int sourceMemoryId;
  final String entityName;
  final double confidence;
  final String type;
}
