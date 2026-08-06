import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myndo/models/action_draft.dart';
import 'package:myndo/screens/actions_screen.dart';
import 'package:myndo/screens/home_screen.dart';

void main() {
  testWidgets('HomeScreen predlog prikaže strukturirano dejanje',
      (tester) async {
    final draft = _action('Zobozdravnik', ActionType.calendarEvent)
      ..date = '2026-08-07'
      ..time = '15:00'
      ..people = ['Ana'];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ActionProposalSection(
            drafts: [draft],
            saving: false,
            onConfirm: () {},
            onMemoryOnly: () {},
          ),
        ),
      ),
    );

    expect(find.text('Predlagano dejanje'), findsOneWidget);
    expect(find.text('Dodaj v koledar'), findsOneWidget);
    expect(find.text('Datum: 2026-08-07'), findsOneWidget);
    expect(find.text('Čas: 15:00'), findsOneWidget);
    expect(find.text('Osebe: Ana'), findsOneWidget);
    expect(find.text('Potrdi dejanje'), findsOneWidget);
    expect(find.text('Samo shrani v spomin'), findsOneWidget);
  });

  testWidgets('Actions zaslon pravilno uporabi vseh sedem filtrov',
      (tester) async {
    final actions = [
      _action('A koledar', ActionType.calendarEvent),
      _action('B opomnik', ActionType.reminder),
      _action('C opravilo', ActionType.task),
      _action('D nakup', ActionType.shoppingList),
      _action('E zaključeno', ActionType.task)..status = ActionStatus.completed,
      _action('F preklicano', ActionType.shoppingList)
        ..status = ActionStatus.cancelled,
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: ActionsScreen(initialActions: actions),
      ),
    );
    final expectations = <String, ({String key, Set<String> titles})>{
      'Koledar': (key: 'calendar', titles: {'A koledar'}),
      'Opomniki': (key: 'reminders', titles: {'B opomnik'}),
      'Opravila': (key: 'tasks', titles: {'C opravilo', 'E zaključeno'}),
      'Nakupi': (key: 'shopping', titles: {'D nakup', 'F preklicano'}),
      'Zaključena': (key: 'completed', titles: {'E zaključeno'}),
      'Preklicana': (key: 'cancelled', titles: {'F preklicano'}),
      'Vsa': (
        key: 'all',
        titles: actions.map((action) => action.title).toSet()
      ),
    };
    for (final entry in expectations.entries) {
      final filtered = actions
          .where(
            (action) => ActionsScreen.matchesFilter(action, entry.value.key),
          )
          .map((action) => action.title)
          .toSet();
      expect(filtered, entry.value.titles, reason: entry.key);
    }
    await tester.tap(find.widgetWithText(FilterChip, 'Koledar'));
    await tester.pump();
    expect(find.text('A koledar'), findsOneWidget);
    expect(find.text('B opomnik'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('zaključena in preklicana dejanja nimajo akcijskih gumbov',
      (tester) async {
    final completed = _action('Zaključeno', ActionType.task)
      ..status = ActionStatus.completed;
    final cancelled = _action('Preklicano', ActionType.reminder)
      ..status = ActionStatus.cancelled;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              ActionDraftCard(
                action: completed,
                onComplete: () {},
                onCancel: () {},
              ),
              ActionDraftCard(
                action: cancelled,
                onComplete: () {},
                onCancel: () {},
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Zaključi'), findsNothing);
    expect(find.text('Prekliči'), findsNothing);
  });
}

ActionDraft _action(String title, String type) => ActionDraft()
  ..sourceMemoryId = title.hashCode
  ..actionType = type
  ..title = title
  ..status = ActionStatus.confirmed;
