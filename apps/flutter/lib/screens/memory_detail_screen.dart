import 'package:flutter/material.dart';

import '../models/entity_node.dart';
import '../models/memory_item.dart';
import '../services/memory_service.dart';
import '../services/personality_service.dart';
import '../theme/app_spacing.dart';
import 'person_detail_screen.dart';

class MemoryDetailScreen extends StatefulWidget {
  const MemoryDetailScreen({
    super.key,
    required this.memory,
    this.memoryService,
  });

  final MemoryItem memory;
  final MemoryService? memoryService;

  @override
  State<MemoryDetailScreen> createState() => _MemoryDetailScreenState();
}

class _MemoryDetailScreenState extends State<MemoryDetailScreen> {
  late final MemoryService _memoryService =
      widget.memoryService ?? MemoryService.instance;
  late Future<({List<EntityNode> entities, List<MemoryItem> related})> _data;

  @override
  void initState() {
    super.initState();
    _data = _load();
  }

  Future<({List<EntityNode> entities, List<MemoryItem> related})>
      _load() async {
    final results = await Future.wait([
      _memoryService.graph.entitiesForMemory(widget.memory.id),
      _memoryService.graph.relatedMemories(widget.memory.id),
    ]);
    return (
      entities: results[0] as List<EntityNode>,
      related: results[1] as List<MemoryItem>,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Podrobnosti spomina')),
      body: FutureBuilder<
          ({List<EntityNode> entities, List<MemoryItem> related})>(
        future: _data,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Povezav ni bilo mogoče naložiti.'));
          }
          return MemoryDetailContent(
            memory: widget.memory,
            entities: snapshot.data!.entities,
            relatedMemories: snapshot.data!.related,
            onPersonTap: (person) => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => PersonDetailScreen(
                  person: person,
                  memoryService: _memoryService,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class MemoryDetailContent extends StatelessWidget {
  const MemoryDetailContent({
    super.key,
    required this.memory,
    required this.entities,
    required this.relatedMemories,
    this.onPersonTap,
  });

  final MemoryItem memory;
  final List<EntityNode> entities;
  final List<MemoryItem> relatedMemories;
  final ValueChanged<EntityNode>? onPersonTap;
  static const PersonalityService _personality = PersonalityService();

  @override
  Widget build(BuildContext context) {
    final dateTime = [
      if (memory.date?.isNotEmpty ?? false) memory.date!,
      if (memory.time?.isNotEmpty ?? false) memory.time!,
    ].join(' · ');
    final people =
        entities.where((entity) => entity.type == EntityType.person).toList();

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Text(
              memory.title,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _DetailRow(
                        label: 'Tip', value: memory.classification.label),
                    _DetailRow(
                      label: 'Originalno besedilo',
                      value: memory.originalText?.isNotEmpty == true
                          ? memory.originalText!
                          : 'Ni podatka',
                    ),
                    _DetailRow(
                      label: 'Datum in čas',
                      value: dateTime.isEmpty ? 'Ni podatka' : dateTime,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text('Povezane osebe',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            if (people.isNotEmpty)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: people
                    .map(
                      (entity) => ActionChip(
                        avatar: const Icon(Icons.person_outline, size: 16),
                        label: Text(entity.displayName),
                        tooltip: 'Odpri profil osebe ${entity.displayName}',
                        onPressed: () => onPersonTap?.call(entity),
                      ),
                    )
                    .toList(),
              ),
            const SizedBox(height: 24),
            Text('Povezani spomini',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            if (relatedMemories.isEmpty)
              Text(_personality.noUsefulMemories)
            else
              ...relatedMemories.map(
                (related) => Card(
                  child: ListTile(
                    leading: const Icon(Icons.hub_outlined),
                    title: Text(related.title),
                    subtitle: Text(
                      related.originalText?.isNotEmpty == true
                          ? related.originalText!
                          : related.classification.label,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 2),
          Text(value),
        ],
      ),
    );
  }
}
