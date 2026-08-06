import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myndo/models/entity_node.dart';
import 'package:myndo/models/memory_item.dart';
import 'package:myndo/screens/memory_detail_screen.dart';

void main() {
  testWidgets('podrobnosti prikažejo povezane osebe in spomine',
      (tester) async {
    final memory = _memory(
      id: 1,
      title: 'Vijolična',
      originalText: 'Zapomni si, da ima Ana rada vijolično.',
      date: '2026-08-07',
      time: '15:00',
    );
    final ana = EntityNode()
      ..id = 1
      ..type = EntityType.person
      ..displayName = 'Ana'
      ..normalizedName = 'ana'
      ..mentionCount = 3;
    final related = _memory(
      id: 2,
      title: 'Rojstni dan',
      originalText: 'Ana ima rojstni dan v petek.',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MemoryDetailContent(
            memory: memory,
            entities: [ana],
            relatedMemories: [related],
          ),
        ),
      ),
    );

    expect(find.text('Vijolična'), findsOneWidget);
    expect(find.text('Spomin'), findsOneWidget);
    expect(find.text('Zapomni si, da ima Ana rada vijolično.'), findsOneWidget);
    expect(find.text('2026-08-07 · 15:00'), findsOneWidget);
    expect(find.widgetWithText(ActionChip, 'Ana'), findsOneWidget);
    expect(find.text('Povezani spomini'), findsOneWidget);
    expect(find.text('Rojstni dan'), findsOneWidget);
  });

  testWidgets('brez povezav prikaže jasno sporočilo', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MemoryDetailContent(
            memory: _memory(id: 1, title: 'Samostojen', originalText: 'Test'),
            entities: const [],
            relatedMemories: const [],
          ),
        ),
      ),
    );

    expect(
      find.text('Tokrat nisem našel ničesar pomembnega iz preteklosti.'),
      findsOneWidget,
    );
  });
}

MemoryItem _memory({
  required int id,
  required String title,
  required String originalText,
  String? date,
  String? time,
}) {
  return MemoryItem()
    ..id = id
    ..title = title
    ..type = 'memory'
    ..originalText = originalText
    ..date = date
    ..time = time;
}
