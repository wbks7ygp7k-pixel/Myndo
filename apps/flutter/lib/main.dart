import 'package:flutter/material.dart';
import 'models/loom_item.dart';
import 'services/loom_service.dart';

void main() => runApp(const MyndoApp());

class MyndoApp extends StatelessWidget {
  const MyndoApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Myndo Alpha',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF5B5AA8)),
        scaffoldBackgroundColor: const Color(0xFFF7F3EC),
      ),
      home: const MyndoHome(),
    );
  }
}

class MyndoHome extends StatefulWidget {
  const MyndoHome({super.key});
  @override
  State<MyndoHome> createState() => _MyndoHomeState();
}

class _MyndoHomeState extends State<MyndoHome> {
  final _controller = TextEditingController();
  final _loom = LoomService(baseUrl: const String.fromEnvironment('MYNDO_API_URL', defaultValue: 'http://10.0.2.2:8787'));
  final List<LoomItem> _saved = [];
  List<LoomItem> _preview = [];
  bool _loading = false;
  String? _error;

  Future<void> _analyze() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    setState(() { _loading = true; _error = null; });
    try {
      final result = await _loom.analyze(text);
      setState(() => _preview = result.items);
    } catch (e) {
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _save() {
    setState(() {
      _saved.insertAll(0, _preview);
      _preview = [];
      _controller.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('MYNDO'), actions: const [Padding(padding: EdgeInsets.all(16), child: Text('ALPHA 0.1'))]),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text('Odloži misel.', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          const Text('Myndo jo bo razumel in uredil.'),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                TextField(controller: _controller, minLines: 3, maxLines: 6, decoration: const InputDecoration(border: InputBorder.none, hintText: 'Npr. V petek ob treh imam zobozdravnika, potem pa moram še v lekarno.')),
                const SizedBox(height: 12),
                FilledButton.icon(onPressed: _loading ? null : _analyze, icon: const Icon(Icons.auto_awesome), label: Text(_loading ? 'LOOM razmišlja …' : 'Naj Myndo razume')),
              ]),
            ),
          ),
          if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
          if (_preview.isNotEmpty) ...[
            const SizedBox(height: 20),
            const Text('Myndo je razumel', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ..._preview.map((item) => _ItemCard(item: item)),
            FilledButton(onPressed: _save, child: const Text('Potrdi in shrani')),
          ],
          const SizedBox(height: 26),
          const Text('Shranjeno', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          if (_saved.isEmpty) const Padding(padding: EdgeInsets.symmetric(vertical: 28), child: Center(child: Text('Še nobene shranjene misli.'))),
          ..._saved.map((item) => _ItemCard(item: item)),
        ],
      ),
    );
  }
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({required this.item});
  final LoomItem item;
  @override
  Widget build(BuildContext context) {
    final details = [item.type, item.date, item.time, item.listName].whereType<String>().where((e) => e.isNotEmpty).join(' · ');
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: ListTile(
        leading: const CircleAvatar(child: Icon(Icons.check)),
        title: Text(item.title),
        subtitle: Text([details, if (item.items.isNotEmpty) item.items.join(', ')].where((e) => e.isNotEmpty).join('\n')),
        isThreeLine: item.items.isNotEmpty,
      ),
    );
  }
}
