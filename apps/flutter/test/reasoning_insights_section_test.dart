import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myndo/models/reasoning_insight.dart';
import 'package:myndo/screens/home_screen.dart';

void main() {
  testWidgets('HomeScreen reasoning razdelek prikaže shranjeni kontekst',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ReasoningInsightsSection(
            insights: [
              ReasoningInsight(
                title: 'Koristen spomin',
                text: 'Ana ima rada vijolično',
                sourceMemoryId: 1,
                entityName: 'Ana',
                confidence: 0.95,
                type: ReasoningInsightType.preference,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Koristen kontekst iz spomina'), findsOneWidget);
    expect(find.text('Koristen spomin'), findsOneWidget);
    expect(find.text('Ana ima rada vijolično'), findsOneWidget);
    expect(find.widgetWithText(Chip, 'Ana'), findsOneWidget);
    expect(find.text('Že shranjeni spomin'), findsOneWidget);
  });

  testWidgets('opozorilo možnega dvojnika je jasno prikazano', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ReasoningInsightsSection(
            insights: [
              ReasoningInsight(
                title: 'Podoben spomin že obstaja.',
                text: 'Ana ima rada vijolično',
                sourceMemoryId: 1,
                entityName: 'Ana',
                confidence: 0.95,
                type: ReasoningInsightType.potentialDuplicate,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Podoben spomin že obstaja.'), findsOneWidget);
  });
}
