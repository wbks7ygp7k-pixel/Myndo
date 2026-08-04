import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myndo/models/search_result.dart';
import 'package:myndo/screens/memory_screen.dart';

void main() {
  testWidgets('prikaže največ štiri predloge in sproži izbiro', (tester) async {
    String? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SearchSuggestions(onSelected: (value) => selected = value),
        ),
      ),
    );

    expect(find.text('Predlogi za iskanje'), findsOneWidget);
    expect(find.byType(ActionChip), findsNWidgets(4));
    await tester.tap(find.text('Kaj vem o Ani?'));
    expect(selected, 'Kaj vem o Ani?');
  });

  testWidgets('rezultat prikaže snippet, tip, osebo in razlog ujemanja',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SearchResultCard(
            result: const SearchResult(
              memoryId: 1,
              title: 'Kosilo z Ano',
              snippet: 'Z Ano grem na kosilo.',
              type: 'event',
              score: 20,
              matchedTerms: ['kosilo'],
              matchedEntities: ['Ana'],
              date: '2026-08-07',
              time: '12:00',
            ),
            onTap: () {},
            onDelete: () {},
          ),
        ),
      ),
    );

    expect(find.text('Kosilo z Ano'), findsOneWidget);
    expect(find.text('Z Ano grem na kosilo.'), findsOneWidget);
    expect(find.text('Dogodek'), findsOneWidget);
    expect(find.text('2026-08-07 · 12:00'), findsOneWidget);
    expect(find.widgetWithText(Chip, 'Ana'), findsOneWidget);
    expect(find.text('Ujemanje: Ana, kosilo'), findsOneWidget);
  });
}
