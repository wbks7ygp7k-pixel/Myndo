import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myndo/main.dart';
import 'package:myndo/models/action_draft.dart';
import 'package:myndo/screens/actions_screen.dart';
import 'package:myndo/screens/memory_screen.dart';
import 'package:myndo/theme/app_theme.dart';

void main() {
  testWidgets('večji zaslon uporablja NavigationRail', (tester) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: ResponsiveMyndoNavigation(
          selectedIndex: 0,
          onDestinationSelected: (_) {},
          child: const ColoredBox(color: Colors.white),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Domov'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('veliki Windows formati ostanejo omejeni brez overflowa',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final size in const [Size(1600, 900), Size(1920, 1080)]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: ResponsiveMyndoNavigation(
            selectedIndex: 0,
            onDestinationSelected: (_) {},
            child: const Center(
              child: SizedBox(width: 1040, child: Text('Vsebina')),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('ozek zaslon uporablja spodnjo navigacijo brez overflowa',
      (tester) async {
    tester.view.physicalSize = const Size(390, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: ResponsiveMyndoNavigation(
          selectedIndex: 0,
          onDestinationSelected: (_) {},
          child: const ColoredBox(color: Colors.white),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.text('Domov'), findsOneWidget);
    expect(find.text('Spomin'), findsOneWidget);
    expect(find.text('Dejanja'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ozka action kartica ohrani gumbe brez overflowa',
      (tester) async {
    tester.view.physicalSize = const Size(340, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final action = ActionDraft()
      ..sourceMemoryId = 1
      ..actionType = ActionType.calendarEvent
      ..title = 'Daljši naslov koledarskega dogodka'
      ..status = ActionStatus.confirmed;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: ActionDraftCard(
            action: action,
            onComplete: () {},
            onCancel: () {},
          ),
        ),
      ),
    );
    expect(find.text('Zaključi'), findsOneWidget);
    expect(find.text('Prekliči'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('brisanje vedno zahteva potrditev', (tester) async {
    bool? result;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => FilledButton(
            onPressed: () async {
              result = await confirmMemoryDeletion(context, 'Testni spomin');
            },
            child: const Text('Odpri'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Odpri'));
    await tester.pumpAndSettle();
    expect(find.text('Izbriši spomin'), findsOneWidget);
    expect(find.text("Ali želiš izbrisati 'Testni spomin'?"), findsOneWidget);
    await tester.tap(find.text('Prekliči'));
    await tester.pumpAndSettle();
    expect(result, isFalse);
  });
}
