import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myndo/models/daily_brief.dart';
import 'package:myndo/models/memory_item.dart';
import 'package:myndo/models/reasoning_insight.dart';
import 'package:myndo/screens/home_screen.dart';

void main() {
  testWidgets('prazen pregled prikaže mirna osebna sporočila', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: DailyBriefCard(brief: _empty)),
        ),
      ),
    );

    expect(find.text('Današnji pregled'), findsOneWidget);
    expect(find.text('Danes'), findsOneWidget);
    expect(find.text('Naloge'), findsNothing);
    expect(find.text('Nakupi'), findsNothing);
    expect(find.text('To bi ti lahko prišlo prav.'), findsOneWidget);
    expect(find.text('Danes je videti miren dan.'), findsOneWidget);
    expect(
      find.text('Danes nimaš odprtih dejanj. Lepo. 🎉'),
      findsOneWidget,
    );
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
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: DailyBriefCard(brief: brief)),
        ),
      ),
    );

    expect(find.text('Danes'), findsOneWidget);
    expect(find.textContaining('sestanek'), findsOneWidget);
    expect(find.textContaining('kosilo'), findsOneWidget);
    expect(find.text('Naloge'), findsOneWidget);
    expect(find.textContaining('Oddaj poročilo je že zapadlo'), findsOneWidget);
    expect(find.text('Nakupi'), findsOneWidget);
    expect(find.textContaining('eno stvar za kupiti'), findsOneWidget);
    expect(find.text('To bi ti lahko prišlo prav.'), findsOneWidget);
    expect(find.textContaining('Ana ima rada vijolično.'), findsOneWidget);
    expect(find.textContaining('Morda ti bo'), findsNothing);
    expect(find.text('Prihajajoči dogodki'), findsOneWidget);
  });

  testWidgets('kompaktni pregled pokaže največ dva in nato vse',
      (tester) async {
    final brief = DailyBrief(
      todayEvents: [
        _memory('Prvi dogodek'),
        _memory('Drugi dogodek'),
        _memory('Tretji dogodek'),
      ],
      todayTasks: const [],
      shoppingItems: const [],
      reasoningHighlights: const [],
      upcomingEvents: const [],
      overdueItems: const [],
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: DailyBriefCard(brief: brief)),
        ),
      ),
    );
    expect(find.textContaining('prvi dogodek'), findsOneWidget);
    expect(find.textContaining('drugi dogodek'), findsOneWidget);
    expect(find.textContaining('tretji dogodek'), findsNothing);
    await tester.tap(find.text('Prikaži vse'));
    await tester.pump();
    expect(find.textContaining('tretji dogodek'), findsOneWidget);
  });

  testWidgets('koristni spomini izključijo trenutne naloge', (tester) async {
    final brief = DailyBrief(
      todayEvents: const [],
      todayTasks: const [],
      shoppingItems: const [],
      reasoningHighlights: const [
        ReasoningInsight(
          title: 'Naloga',
          text: 'Kupiti moram darilo za Ano',
          sourceMemoryId: 1,
          entityName: 'Ana',
          confidence: 0.9,
          type: ReasoningInsightType.relatedFact,
        ),
        ReasoningInsight(
          title: 'Preferenca',
          text: 'Ana ima rada vijolično barvo',
          sourceMemoryId: 2,
          entityName: 'Ana',
          confidence: 0.9,
          type: ReasoningInsightType.preference,
        ),
      ],
      upcomingEvents: const [],
      overdueItems: const [],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: DailyBriefCard(brief: brief)),
        ),
      ),
    );

    expect(find.text('Ana ima rada vijolično barvo.'), findsOneWidget);
    expect(find.textContaining('Kupiti moram darilo'), findsNothing);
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
