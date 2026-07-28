import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myndo/models/classification.dart';
import 'package:myndo/models/loom_item.dart';
import 'package:myndo/models/memory_item.dart';
import 'package:myndo/screens/home_screen.dart';

void main() {
  const json = <String, dynamic>{
    'type': 'event',
    'title': 'Kosilo',
    'original_text': 'Jutri ob 12 imam kosilo z Ano.',
    'date': '2026-07-29',
    'time': '12:00',
    'list_name': null,
    'items': <String>['Rezerviraj mizo'],
    'people': <String>['Ana'],
    'confidence': 0.91,
    'needs_confirmation': true,
  };

  test('LoomItem.fromJson ohrani strukturirane podatke', () {
    final item = LoomItem.fromJson(json);

    expect(item.type, Classification.event);
    expect(item.title, 'Kosilo');
    expect(item.originalText, 'Jutri ob 12 imam kosilo z Ano.');
    expect(item.date, '2026-07-29');
    expect(item.time, '12:00');
    expect(item.items, ['Rezerviraj mizo']);
    expect(item.people, ['Ana']);
    expect(item.confidence, 0.91);
    expect(item.needsConfirmation, isTrue);
  });

  test('klasifikacijski model podpira vse tipe in varno privzeto vrednost', () {
    expect(Classification.values.map((value) => value.name), [
      'event',
      'task',
      'reminder',
      'memory',
      'idea',
      'list',
      'preference',
    ]);
    expect(Classification.fromValue('TASK'), Classification.task);
    expect(Classification.fromValue('legacy-value'), Classification.memory);
    expect(Classification.preference.label, 'Preferenca');
  });

  test('LoomItem se v celoti preslika v MemoryItem', () {
    final loomItem = LoomItem.fromJson(json);
    final timestamp = DateTime(2026, 7, 28, 10);
    final memory = MemoryItem.fromLoomItem(loomItem, timestamp: timestamp);

    expect(memory.classification, Classification.event);
    expect(memory.type, 'event');
    expect(memory.originalText, loomItem.originalText);
    expect(memory.confidence, loomItem.confidence);
    expect(memory.needsConfirmation, isTrue);
    expect(memory.people, ['Ana']);
    expect(memory.date, '2026-07-29');
    expect(memory.time, '12:00');
    expect(memory.items, ['Rezerviraj mizo']);
    expect(memory.createdAt, timestamp);
    expect(memory.updatedAt, timestamp);
  });

  testWidgets('predogled prikaže klasifikacijo in strukturirane podatke',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LoomPreviewCard(item: LoomItem.fromJson(json)),
        ),
      ),
    );

    expect(find.text('Dogodek'), findsOneWidget);
    expect(find.textContaining('91 % zanesljivost'), findsOneWidget);
    expect(find.text('Preveri pred shranjevanjem'), findsOneWidget);
    expect(find.textContaining('Osebe: Ana'), findsOneWidget);
    expect(find.textContaining('Elementi: Rezerviraj mizo'), findsOneWidget);
  });
}
