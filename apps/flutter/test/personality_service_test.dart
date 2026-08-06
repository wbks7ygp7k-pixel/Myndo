import 'package:flutter_test/flutter_test.dart';
import 'package:myndo/models/action_draft.dart';
import 'package:myndo/models/memory_item.dart';
import 'package:myndo/models/reasoning_insight.dart';
import 'package:myndo/models/entity_node.dart';
import 'package:myndo/models/person_profile.dart';
import 'package:myndo/services/personality_service.dart';

void main() {
  const personality = PersonalityService();

  test('ustvari kratke dnevne povzetke', () {
    final event = MemoryItem()
      ..title = 'Trening'
      ..type = 'event'
      ..time = '15:00';
    final shopping = MemoryItem()
      ..title = 'Nakup'
      ..type = 'list'
      ..items = ['mleko', 'kruh'];
    final action = ActionDraft()
      ..sourceMemoryId = 1
      ..actionType = ActionType.task
      ..title = 'Pokliči mamo';

    expect(personality.todayEvent(event), '📅 Danes imaš trening ob 15.00.');
    expect(
      personality.shoppingSummary([shopping]),
      '🛒 Na seznamu imaš še 2 stvari za kupiti.',
    );
    expect(
      personality.actionSummary([action]),
      '⚡ Še eno dejanje čaka nate.',
    );
  });

  test('centralizira reasoning, duplicate in prazna stanja', () {
    const duplicate = ReasoningInsight(
      title: 'Podoben spomin',
      text: 'Ana ima rada vijolično',
      sourceMemoryId: 1,
      entityName: 'Ana',
      confidence: 0.9,
      type: ReasoningInsightType.potentialDuplicate,
    );
    expect(personality.reasoningIntro, 'To sem našel v tvojem spominu:');
    expect(personality.insightTitle(duplicate), 'To si mi že omenil.');
    expect(personality.calmDay, 'Danes je videti miren dan.');
    expect(
      personality.noUsefulMemories,
      'Tokrat nisem našel ničesar pomembnega iz preteklosti.',
    );
    expect(
      personality.noOpenActions,
      'Danes nimaš odprtih dejanj. Lepo. 🎉',
    );
  });

  test('naravno oblikuje današnjo nalogo z uro', () {
    final task = MemoryItem()
      ..title = 'Pokliči mamo'
      ..type = 'task'
      ..time = '08:00';

    expect(
      personality.todayTask(task),
      '✅ Danes moraš ob 08.00 poklicati mamo.',
    );
  });

  test('naravno oblikuje današnjo nalogo brez ure', () {
    final task = MemoryItem()
      ..title = 'Pokliči Lariso'
      ..type = 'task';

    expect(personality.todayTask(task), '✅ Danes moraš poklicati Lariso.');
  });

  test('koristni spomini nimajo ponovljene uvodne fraze', () {
    const first = ReasoningInsight(
      title: 'Preferenca',
      text: 'Ana ima rada vijolično barvo',
      sourceMemoryId: 1,
      entityName: 'Ana',
      confidence: 0.9,
      type: ReasoningInsightType.preference,
    );
    const second = ReasoningInsight(
      title: 'Dejstvo',
      text: 'Ana rada bere',
      sourceMemoryId: 2,
      entityName: 'Ana',
      confidence: 0.8,
      type: ReasoningInsightType.relatedFact,
    );

    expect(
        personality.reasoningSummary(first), 'Ana ima rada vijolično barvo.');
    expect(personality.reasoningSummary(second), 'Ana rada bere.');
    expect(personality.reasoningSummary(first), isNot(contains('Morda')));
  });

  test('med koristne spomine vključi le preference in shranjena dejstva', () {
    const insights = [
      ReasoningInsight(
        title: 'Preferenca',
        text: 'Ana ima rada vijolično',
        sourceMemoryId: 1,
        entityName: 'Ana',
        confidence: 0.9,
        type: ReasoningInsightType.preference,
      ),
      ReasoningInsight(
        title: 'Spomin',
        text: 'Ana rada bere',
        sourceMemoryId: 2,
        entityName: 'Ana',
        confidence: 0.8,
        type: ReasoningInsightType.relatedFact,
      ),
      ReasoningInsight(
        title: 'Naloga',
        text: 'Kupiti moram darilo za Ano',
        sourceMemoryId: 3,
        entityName: 'Ana',
        confidence: 0.8,
        type: ReasoningInsightType.relatedFact,
      ),
      ReasoningInsight(
        title: 'Dogodek',
        text: 'Z Ano grem na kosilo',
        sourceMemoryId: 4,
        entityName: 'Ana',
        confidence: 0.8,
        type: ReasoningInsightType.potentialDuplicate,
      ),
    ];

    final useful = personality.usefulMemories(insights);
    expect(useful.map((insight) => insight.type), [
      ReasoningInsightType.preference,
      ReasoningInsightType.relatedFact,
    ]);
  });

  test('lokalno sestavi povzetek pogosto omenjene osebe', () {
    final ana = EntityNode()
      ..displayName = 'Ana'
      ..normalizedName = 'ana'
      ..type = EntityType.person
      ..mentionCount = 4;
    final memory = MemoryItem()
      ..title = 'Vijolična'
      ..type = 'preference';
    final profile = PersonProfile(
      person: ana,
      memories: [memory],
      firstMentioned: DateTime(2026),
      lastMentioned: DateTime(2026),
      importance: 1,
      currentKnowledge: const [],
      preferences: [memory],
      events: const [],
      openActions: const [],
      relatedPeople: const [],
      recentMemories: [memory],
    );

    expect(
      personality.personSummary(profile, maximumMentionCount: 4),
      'Ana je ena izmed oseb, ki jih najpogosteje omenjaš.',
    );
  });

  test('povzetek uporabi dejanski kontekst rojstnih dni', () {
    final ana = EntityNode()
      ..displayName = 'Ana'
      ..normalizedName = 'ana'
      ..type = EntityType.person
      ..mentionCount = 2;
    final birthday = MemoryItem()
      ..title = 'Anin rojstni dan'
      ..type = 'event';
    final profile = PersonProfile(
      person: ana,
      memories: [birthday],
      firstMentioned: DateTime(2026),
      lastMentioned: DateTime(2026),
      importance: 1,
      currentKnowledge: const [],
      preferences: const [],
      events: [birthday],
      openActions: const [],
      relatedPeople: const [],
      recentMemories: [birthday],
    );

    expect(
      personality.personSummary(profile, maximumMentionCount: 5),
      'Ano največkrat omenjaš v povezavi z rojstnimi dnevi.',
    );
  });
}
