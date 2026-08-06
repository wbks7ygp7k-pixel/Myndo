import '../models/action_draft.dart';
import '../models/memory_item.dart';
import '../models/person_profile.dart';
import '../models/reasoning_insight.dart';

class PersonalityService {
  const PersonalityService();

  String greeting(DateTime now) {
    if (now.hour < 12) return 'Dobro jutro.';
    if (now.hour < 18) return 'Dober dan.';
    return 'Dober večer.';
  }

  String get usefulMemoryTitle => 'To bi ti lahko prišlo prav.';
  String get dailyTitle => 'Današnji pregled';
  String get todayTitle => 'Danes';
  String get tasksTitle => 'Naloge';
  String get shoppingTitle => 'Nakupi';
  String get upcomingTitle => 'Prihajajoči dogodki';
  String get openActionsTitle => 'Odprta dejanja';
  String get reasoningIntro => 'To sem našel v tvojem spominu:';
  String get duplicateMessage => 'To si mi že omenil.';
  String get noOpenActions => 'Danes nimaš odprtih dejanj. Lepo. 🎉';
  String get calmDay => 'Danes je videti miren dan.';
  String get noUsefulMemories =>
      'Tokrat nisem našel ničesar pomembnega iz preteklosti.';
  String get noMemories => 'Še ni shranjenih spominov.';
  String get noMatchingMemory => 'Tokrat nisem našel ustreznega spomina.';
  String get noFilteredActions => 'Za ta filter ni dejanj.';
  String get analysisUnavailable =>
      'Myndo tega trenutno ni mogel razumeti. Poskusi znova.';
  String get saveUnavailable => 'Shranjevanje ni uspelo. Poskusi znova.';
  String get voiceUnavailable => 'Glasovni vnos se ni odprl. Poskusi znova.';

  String personSummary(
    PersonProfile profile, {
    required int maximumMentionCount,
  }) {
    if (profile.memoryCount > 0 &&
        profile.person.mentionCount >= maximumMentionCount) {
      return '${profile.name} je ena izmed oseb, ki jih najpogosteje omenjaš.';
    }
    final allEvents =
        profile.memories.where((memory) => memory.type == 'event');
    final allPreferences = profile.memories.where(
      (memory) => memory.type == 'preference' || memory.type == 'memory',
    );
    if (allEvents.length > allPreferences.length && allEvents.isNotEmpty) {
      final hasBirthday = allEvents.any((event) {
        final text = '${event.title} ${event.originalText ?? ''}'.toLowerCase();
        return text.contains('rojstni');
      });
      final context =
          hasBirthday ? 'v povezavi z rojstnimi dnevi' : 'v povezavi z dogodki';
      return '${_accusative(profile.name)} največkrat omenjaš $context.';
    }
    if (allPreferences.isNotEmpty) {
      return 'O ${profile.name} si si zapomnil nekaj osebnih podrobnosti.';
    }
    return '${profile.name} se pojavlja v ${profile.memoryCount} ${_memoryWord(profile.memoryCount)}.';
  }

  String todayEvent(MemoryItem memory) =>
      '📅 Danes imaš ${_lowerFirst(memory.title)}${_time(memory.time)}.';

  String todayTask(MemoryItem memory) {
    final task = _taskInfinitive(memory.title);
    final time = memory.time?.isNotEmpty == true
        ? ' ob ${memory.time!.replaceAll(':', '.')}'
        : '';
    return time.isEmpty ? '✅ Danes moraš $task.' : '✅ Danes moraš$time $task.';
  }

  String overdueTask(MemoryItem memory) => '⏰ ${memory.title} je že zapadlo.';

  String shoppingSummary(List<MemoryItem> memories) {
    final count = memories.fold<int>(
      0,
      (total, memory) =>
          total + (memory.items.isEmpty ? 1 : memory.items.length),
    );
    if (count == 1) return '🛒 Na seznamu imaš še eno stvar za kupiti.';
    return '🛒 Na seznamu imaš še $count stvari za kupiti.';
  }

  String actionSummary(List<ActionDraft> actions) {
    if (actions.length == 1) return '⚡ Še eno dejanje čaka nate.';
    return '⚡ Čakajo te še ${actions.length} dejanja.';
  }

  String reasoningSummary(ReasoningInsight insight) => _sentence(insight.text);

  bool isUsefulMemory(ReasoningInsight insight) {
    final isLongTermType = insight.type == ReasoningInsightType.preference ||
        insight.type == ReasoningInsightType.relatedFact;
    return isLongTermType && !_looksOperational(insight.text);
  }

  List<ReasoningInsight> usefulMemories(
    Iterable<ReasoningInsight> insights,
  ) =>
      insights.where(isUsefulMemory).toList(growable: false);

  String upcomingEvent(MemoryItem memory) =>
      '📅 Kmalu te čaka ${_lowerFirst(memory.title)}${_dateTime(memory)}.';

  String insightTitle(ReasoningInsight insight) {
    return insight.type == ReasoningInsightType.potentialDuplicate
        ? duplicateMessage
        : usefulMemoryTitle;
  }

  static String _time(String? time) =>
      time?.isNotEmpty == true ? ' ob ${time!.replaceAll(':', '.')}' : '';

  static String _dateTime(MemoryItem memory) {
    final values = [memory.date, memory.time]
        .whereType<String>()
        .where((value) => value.isNotEmpty)
        .join(' ob ');
    return values.isEmpty ? '' : ' ($values)';
  }

  static String _lowerFirst(String value) {
    if (value.isEmpty) return value;
    return '${value[0].toLowerCase()}${value.substring(1)}';
  }

  static String _taskInfinitive(String title) {
    final trimmed = title.trim().replaceAll(RegExp(r'[.!?]+$'), '');
    if (trimmed.isEmpty) return trimmed;

    final words = trimmed.split(RegExp(r'\s+'));
    const infinitives = <String, String>{
      'pokliči': 'poklicati',
      'kupi': 'kupiti',
      'napiši': 'napisati',
      'pošlji': 'poslati',
      'oddaj': 'oddati',
      'uredi': 'urediti',
      'preveri': 'preveriti',
      'rezerviraj': 'rezervirati',
      'plačaj': 'plačati',
      'obišči': 'obiskati',
    };
    final first = words.first.toLowerCase();
    words[0] = infinitives[first] ?? _lowerFirst(words.first);
    return words.join(' ');
  }

  static bool _looksOperational(String text) {
    final normalized = text.trim().toLowerCase();
    return RegExp(
      r'\b(moram|moraš|kupi|kupiti|opomni|spomni me|pokliči|naredi|oddaj|grem|imam)\b',
    ).hasMatch(normalized);
  }

  static String _accusative(String name) {
    if (name.toLowerCase().endsWith('a')) {
      return '${name.substring(0, name.length - 1)}o';
    }
    return name;
  }

  static String _memoryWord(int count) => count == 1 ? 'spominu' : 'spominih';

  static String _sentence(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty || trimmed.endsWith('.')) return trimmed;
    return '$trimmed.';
  }
}
