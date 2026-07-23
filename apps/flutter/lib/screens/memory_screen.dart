import 'package:flutter/material.dart';

import '../models/memory_item.dart';
import '../services/memory_service.dart';

class MemoryScreen extends StatefulWidget {
  const MemoryScreen({super.key});

  @override
  State<MemoryScreen> createState() => _MemoryScreenState();
}

class _MemoryScreenState extends State<MemoryScreen> {
  final MemoryService _memory = MemoryService.instance;

  final TextEditingController _searchController =
      TextEditingController();

  List<MemoryItem> _memories = [];
  List<MemoryItem> _filtered = [];

  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final list = await _memory.getAllMemories();

    list.sort(
      (a, b) => b.createdAt.compareTo(a.createdAt),
    );

    if (!mounted) return;

    setState(() {
      _memories = list;
      _filtered = List.from(list);
      _loading = false;
    });
  }

  void _filter(String value) {
    final query = value.toLowerCase().trim();

    if (query.isEmpty) {
      setState(() {
        _filtered = List.from(_memories);
      });
      return;
    }

    setState(() {
      _filtered = _memories.where((memory) {
        return memory.title.toLowerCase().contains(query) ||
            (memory.description ?? "")
                .toLowerCase()
                .contains(query) ||
            memory.type.toLowerCase().contains(query);
      }).toList();
    });
  }

  Future<void> _deleteMemory(MemoryItem memory) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Izbriši spomin"),
        content: Text(
          "Ali želiš izbrisati '${memory.title}'?",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Prekliči"),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Izbriši"),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    await _memory.deleteMemory(memory.id);

    await _load();

    _filter(_searchController.text);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Spomin je izbrisan."),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Memory Engine"),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: TextField(
                    controller: _searchController,
                    onChanged: _filter,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search),
                      hintText: "Poišči spomin...",
                      border: OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: _filtered.isEmpty
                      ? const Center(
                          child: Text(
                            "Ni najdenih spominov.",
                            style: TextStyle(fontSize: 18),
                          ),
                        )
                      : ListView.builder(
                          itemCount: _filtered.length,
                          itemBuilder: (context, index) {
                            final memory = _filtered[index];

                            return Card(
                              margin:
                                  const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              child: ListTile(
                                leading: const CircleAvatar(
                                  child: Icon(Icons.memory),
                                ),
                                title: Text(memory.title),
                                subtitle: Text(
                                  memory.description ?? "",
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(memory.type),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        color: Colors.red,
                                      ),
                                      onPressed: () =>
                                          _deleteMemory(memory),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}