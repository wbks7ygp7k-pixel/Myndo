import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'screens/memory_screen.dart';
import 'services/memory_service.dart';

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
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF5B5AA8),
        ),
        scaffoldBackgroundColor: const Color(0xFFF7F3EC),
      ),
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

  final List<Widget> _screens = const [
    HomeScreen(),
    MemoryScreen(),
  ];

  void _selectScreen(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: _screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _selectScreen,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Domov',
          ),
          NavigationDestination(
            icon: Icon(Icons.psychology_outlined),
            selectedIcon: Icon(Icons.psychology),
            label: 'Memory',
          ),
        ],
      ),
    );
  }
}
