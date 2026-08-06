import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'screens/actions_screen.dart';
import 'screens/memory_screen.dart';
import 'services/memory_service.dart';
import 'theme/app_spacing.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await MemoryService.instance.initialize();

  runApp(const MyndoApp());
}

class MyndoApp extends StatelessWidget {
  const MyndoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Myndo Alpha',
      theme: AppTheme.light,
      home: const MyndoShell(),
    );
  }
}

class MyndoShell extends StatefulWidget {
  const MyndoShell({super.key});

  @override
  State<MyndoShell> createState() => _MyndoShellState();
}

class _MyndoShellState extends State<MyndoShell> {
  int _selectedIndex = 0;
  int _memoryRevision = 0;
  int _actionsRevision = 0;

  void _selectScreen(int index) {
    setState(() {
      _selectedIndex = index;
      if (index == 1) _memoryRevision += 1;
      if (index == 2) _actionsRevision += 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      const HomeScreen(),
      MemoryScreen(key: ValueKey(_memoryRevision)),
      ActionsScreen(key: ValueKey(_actionsRevision)),
    ];
    return ResponsiveMyndoNavigation(
      selectedIndex: _selectedIndex,
      onDestinationSelected: _selectScreen,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 180),
        child: KeyedSubtree(
          key: ValueKey(_selectedIndex),
          child: screens[_selectedIndex],
        ),
      ),
    );
  }
}

class ResponsiveMyndoNavigation extends StatelessWidget {
  const ResponsiveMyndoNavigation({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.child,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final Widget child;

  static const destinations = [
    NavigationDestination(
      icon: Icon(Icons.home_outlined),
      selectedIcon: Icon(Icons.home),
      label: 'Domov',
    ),
    NavigationDestination(
      icon: Icon(Icons.psychology_outlined),
      selectedIcon: Icon(Icons.psychology),
      label: 'Spomin',
    ),
    NavigationDestination(
      icon: Icon(Icons.bolt_outlined),
      selectedIcon: Icon(Icons.bolt),
      label: 'Dejanja',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide =
            constraints.maxWidth >= AppSpacing.navigationRailBreakpoint;
        if (wide) {
          return Scaffold(
            body: Row(
              children: [
                NavigationRail(
                  extended: constraints.maxWidth >= 1280,
                  selectedIndex: selectedIndex,
                  onDestinationSelected: onDestinationSelected,
                  leading: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: CircleAvatar(child: Text('M')),
                  ),
                  destinations: destinations
                      .map(
                        (item) => NavigationRailDestination(
                          icon: item.icon,
                          selectedIcon: item.selectedIcon,
                          label: Text(item.label),
                        ),
                      )
                      .toList(),
                ),
                const VerticalDivider(width: 1),
                Expanded(child: child),
              ],
            ),
          );
        }
        return Scaffold(
          body: child,
          bottomNavigationBar: NavigationBar(
            selectedIndex: selectedIndex,
            onDestinationSelected: onDestinationSelected,
            destinations: destinations,
          ),
        );
      },
    );
  }
}
