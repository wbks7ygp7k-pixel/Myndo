import 'classification.dart';

class LoomItem {
  const LoomItem({
    required this.type,
    required this.title,
    required this.originalText,
    required this.items,
    required this.people,
    required this.confidence,
    required this.needsConfirmation,
    this.date,
    this.time,
    this.listName,
  });

  final Classification type;
  final String title;
  final String originalText;
  final String? date;
  final String? time;
  final String? listName;
  final List<String> items;
  final List<String> people;
  final double confidence;
  final bool needsConfirmation;

  factory LoomItem.fromJson(Map<String, dynamic> json) => LoomItem(
        type: Classification.fromValue(json['type'] as String?),
        title: json['title'] as String? ?? '',
        originalText: json['original_text'] as String? ?? '',
        date: json['date'] as String?,
        time: json['time'] as String?,
        listName: json['list_name'] as String?,
        items: List<String>.from(json['items'] as List? ?? const []),
        people: List<String>.from(json['people'] as List? ?? const []),
        confidence: (json['confidence'] as num?)?.toDouble() ?? 0,
        needsConfirmation: json['needs_confirmation'] as bool? ?? false,
      );

  LoomItem copyWith({Classification? type}) => LoomItem(
        type: type ?? this.type,
        title: title,
        originalText: originalText,
        date: date,
        time: time,
        listName: listName,
        items: items,
        people: people,
        confidence: confidence,
        needsConfirmation: needsConfirmation,
      );

  Map<String, dynamic> toJson() => {
        'type': type.name,
        'title': title,
        'original_text': originalText,
        'date': date,
        'time': time,
        'list_name': listName,
        'items': items,
        'people': people,
        'confidence': confidence,
        'needs_confirmation': needsConfirmation,
      };
}
