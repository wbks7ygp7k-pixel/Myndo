import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myndo/models/entity_node.dart';
import 'package:myndo/models/action_draft.dart';
import 'package:myndo/models/memory_item.dart';
import 'package:myndo/models/person_profile.dart';
import 'package:myndo/models/search_result.dart';
import 'package:myndo/screens/memory_detail_screen.dart';
import 'package:myndo/screens/memory_screen.dart';
import 'package:myndo/screens/person_detail_screen.dart';

void main() {
  final ana = EntityNode()
    ..id = 1
    ..type = EntityType.person
    ..displayName = 'Ana'
    ..normalizedName = 'ana'
    ..mentionCount = 4;

  testWidgets('profil prikaže vse glavne razdelke', (tester) async {
    final preference = _memory('Vijolična', 'preference');
    final extraPreference = _memory('Rada bere', 'preference')..id = 2;
    final event = _memory('Kosilo', 'event')..id = 3;
    final recent = _memory('Spoznala Lariso', 'idea')..id = 4;
    final bojan = EntityNode()
      ..id = 2
      ..type = EntityType.person
      ..displayName = 'Bojan'
      ..normalizedName = 'bojan';
    final action = ActionDraft()
      ..id = 1
      ..sourceMemoryId = 5
      ..actionType = ActionType.task
      ..title = 'Kupi darilo';
    final profile = PersonProfile(
      person: ana,
      memories: [preference],
      firstMentioned: DateTime(2026, 1, 1),
      lastMentioned: DateTime(2026, 1, 2),
      importance: 3,
      currentKnowledge: const [
        PersonKnowledge(
          text: 'Rada ima vijolično barvo.',
          type: PersonKnowledgeType.preference,
          sourceMemoryId: 1,
        ),
      ],
      preferences: [extraPreference],
      events: [event],
      openActions: [action],
      relatedPeople: [PersonConnection(person: bojan, sharedMemories: 1)],
      recentMemories: [recent],
    );
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: PersonDetailContent(profile: profile, maximumMentions: 4),
      ),
    ));

    expect(find.text('Ana'), findsOneWidget);
    expect(find.text('★★★☆☆'), findsOneWidget);
    expect(find.text('Kaj trenutno vem'), findsOneWidget);
    expect(find.text('Preference'), findsOneWidget);
    for (final title in [
      'Dogodki',
      'Odprta dejanja',
      'Povezane osebe',
      'Zadnji spomini',
    ]) {
      await tester.scrollUntilVisible(
        find.text(title),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(title), findsOneWidget);
    }
  });

  testWidgets('prazni sekundarni razdelki niso prikazani', (tester) async {
    final profile = PersonProfile(
      person: ana,
      memories: const [],
      firstMentioned: null,
      lastMentioned: null,
      importance: 1,
      currentKnowledge: const [],
      preferences: const [],
      events: const [],
      openActions: const [],
      relatedPeople: const [],
      recentMemories: const [],
    );
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: PersonDetailContent(profile: profile, maximumMentions: 0),
      ),
    ));

    expect(find.text('Kaj trenutno vem'), findsOneWidget);
    expect(find.text('Odprta dejanja'), findsNothing);
    expect(find.text('Povezane osebe'), findsNothing);
    expect(find.text('Zadnji spomini'), findsNothing);
  });

  testWidgets('klik osebe v Memory Detail sproži navigacijo', (tester) async {
    EntityNode? selected;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: MemoryDetailContent(
          memory: _memory('Spomin', 'memory'),
          entities: [ana],
          relatedMemories: const [],
          onPersonTap: (person) => selected = person,
        ),
      ),
    ));
    await tester.tap(find.widgetWithText(ActionChip, 'Ana'));
    expect(selected?.id, ana.id);
  });

  testWidgets('oseba je samostojen prvi tip iskalnega rezultata',
      (tester) async {
    var tapped = false;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Column(children: [
          PersonSearchResultCard(person: ana, onTap: () => tapped = true),
          SearchResultCard(
            result: const SearchResult(
              memoryId: 1,
              title: 'Spomin o Ani',
              snippet: 'Ana ima rada vijolično.',
              type: 'memory',
              score: 10,
              matchedTerms: ['Ana'],
              matchedEntities: ['Ana'],
              date: null,
              time: null,
            ),
            onTap: () {},
            onDelete: () {},
          ),
        ]),
      ),
    ));
    expect(find.byKey(const ValueKey('person-search-result')), findsOneWidget);
    final personCard = find.byKey(const ValueKey('person-search-result'));
    expect(personCard, findsOneWidget);
    await tester
        .tap(find.descendant(of: personCard, matching: find.text('Ana')));
    expect(tapped, isTrue);
  });
}

MemoryItem _memory(String title, String type) => MemoryItem()
  ..id = 1
  ..title = title
  ..type = type
  ..originalText = title;
