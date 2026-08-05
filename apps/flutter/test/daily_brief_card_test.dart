import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myndo/models/daily_brief.dart';
import 'package:myndo/models/memory_item.dart';
import 'package:myndo/models/reasoning_insight.dart';
import 'package:myndo/screens/home_screen.dart';

void main() {
  testWidgets('prazen pregled skrije prazne razdelke', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: DailyBriefCard(brief: _empty))),
    );

    expect(find.text('Današnji pregled'), findsOneWidget);
    expect(find.text('📅 Danes'), findsNothing);
    expect(find.text('✅ Naloge'), findsNothing);
    expect(find.text('🛒 Nakupi'), findsNothing);
    expect(find.text('💡 Koristen spomin'), findsNothing);
  });

  testWidgets('prikaže dogodke, zapadle naloge, reasoning in nakupe',
      (tester) async {
    final brief = DailyBrief(
      todayEvents: [_memory('Sestanek'), _memory('Kosilo')],
      todayTasks: const [],
      shoppingItems: [_memory('Kupiti mleko')],
      reasoningHighlights: const [
        ReasoningInsight(
          title: 'Koristen spomin',
          text: 'Ana ima rada vijolično.',
          sourceMemoryId: 1,
          entityName: 'Ana',
          confidence: 0.9,
          type: ReasoningInsightType.preference,
        ),
      ],
      upcomingEvents: [_memory('Jutrišnji dogodek')],
      overdueItems: [_memory('Oddaj poročilo')],
    );

    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: DailyBriefCard(brief: brief))),
    );

    expect(find.text('📅 Danes'), findsOneWidget);
    expect(find.text('Sestanek'), findsOneWidget);
    expect(find.text('Kosilo'), findsOneWidget);
    expect(find.text('✅ Naloge'), findsOneWidget);
    expect(find.text('Zapadlo: Oddaj poročilo'), findsOneWidget);
    expect(find.text('🛒 Nakupi'), findsOneWidget);
    expect(find.text('Kupiti mleko'), findsOneWidget);
    expect(find.text('💡 Koristen spomin'), findsOneWidget);
    expect(find.text('Ana ima rada vijolično.'), findsOneWidget);
    expect(find.text('📅 Prihajajoči dogodki'), findsOneWidget);
  });
}

const _empty = DailyBrief(
  todayEvents: [],
  todayTasks: [],
  shoppingItems: [],
  reasoningHighlights: [],
  upcomingEvents: [],
  overdueItems: [],
);

MemoryItem _memory(String title) => MemoryItem()
  ..title = title
  ..type = 'memory'
  ..confidence = 0.9;
