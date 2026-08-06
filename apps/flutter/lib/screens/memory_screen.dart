import 'package:flutter/material.dart';

import '../models/classification.dart';
import '../models/memory_item.dart';
import '../models/entity_node.dart';
import '../models/search_result.dart';
import '../services/memory_search_service.dart';
import '../services/memory_service.dart';
import '../services/personality_service.dart';
import '../services/person_profile_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import 'memory_detail_screen.dart';
import 'person_detail_screen.dart';

class MemoryScreen extends StatefulWidget {
  const MemoryScreen({super.key});

  @override
  State<MemoryScreen> createState() => _MemoryScreenState();
}

class _MemoryScreenState extends State<MemoryScreen> {
  static const PersonalityService _personality = PersonalityService();
  final MemoryService _memory = MemoryService.instance;
  late final MemorySearchService _search = MemorySearchService(_memory.graph);
  late final PersonProfileService _profiles =
      PersonProfileService(_memory.database);
  final TextEditingController _searchController = TextEditingController();

  List<MemoryItem> _memories = [];
  List<MemoryItem> _filtered = [];
  List<SearchResult> _results = [];
  List<EntityNode> _peopleResults = [];
  Classification? _selectedClassification;
  bool _loading = true;
  bool _searching = false;
  int _searchGeneration = 0;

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
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    if (!mounted) return;
    setState(() {
      _memories = list;
      _filtered = List.from(list);
      _loading = false;
    });
  }

  Future<void> _filter([String? value]) async {
    final query = (value ?? _searchController.text).trim();
    final generation = ++_searchGeneration;
    if (query.isNotEmpty) {
      setState(() => _searching = true);
      final values = await Future.wait([
        _profiles.searchPeople(query),
        _search.search(query),
      ]);
      if (!mounted || generation != _searchGeneration) return;
      setState(() {
        _peopleResults = values[0] as List<EntityNode>;
        _results = (values[1] as List<SearchResult>).where((result) {
          return _selectedClassification == null ||
              result.type == _selectedClassification!.name;
        }).toList();
        _searching = false;
      });
      return;
    }

    setState(() {
      _results = [];
      _peopleResults = [];
      _searching = false;
      _filtered = _memories.where((memory) {
        return _selectedClassification == null ||
            memory.classification == _selectedClassification;
      }).toList();
    });
  }

  void _useSuggestion(String suggestion) {
    _searchController.text = suggestion;
    _searchController.selection = TextSelection.collapsed(
      offset: suggestion.length,
    );
    _filter(suggestion);
  }

  Future<void> _deleteMemory(MemoryItem memory) async {
    final confirm = await confirmMemoryDeletion(context, memory.title);
    if (confirm != true) return;

    await _memory.deleteMemory(memory.id);
    await _load();
    await _filter(_searchController.text);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Spomin je izbrisan.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Spomin')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppSpacing.maxContentWidth,
                ),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: TextField(
                        controller: _searchController,
                        onChanged: _filter,
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: _searchController.text.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Počisti iskanje',
                                  onPressed: () {
                                    _searchController.clear();
                                    _filter('');
                                  },
                                  icon: const Icon(Icons.clear),
                                ),
                          hintText: 'Išči po pomenu ...',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    SearchSuggestions(onSelected: _useSuggestion),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                      child: DropdownButtonFormField<Classification?>(
                        initialValue: _selectedClassification,
                        decoration: const InputDecoration(
                          labelText: 'Klasifikacija',
                          border: OutlineInputBorder(),
                        ),
                        items: [
                          const DropdownMenuItem<Classification?>(
                            value: null,
                            child: Text('Vse klasifikacije'),
                          ),
                          ...Classification.values.map(
                            (classification) =>
                                DropdownMenuItem<Classification?>(
                              value: classification,
                              child: Text(classification.label),
                            ),
                          ),
                        ],
                        onChanged: (classification) {
                          _selectedClassification = classification;
                          _filter();
                        },
                      ),
                    ),
                    Expanded(child: _buildResults()),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildResults() {
    if (_searching) return const Center(child: CircularProgressIndicator());
    final hasQuery = _searchController.text.trim().isNotEmpty;
    final itemCount =
        hasQuery ? _peopleResults.length + _results.length : _filtered.length;
    if (itemCount == 0) {
      return Center(
        child: Text(
          _searchController.text.trim().isEmpty
              ? _personality.noMemories
              : _personality.noMatchingMemory,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 16),
        ),
      );
    }
    return ListView.builder(
      itemCount: itemCount,
      itemBuilder: (context, index) {
        if (hasQuery) {
          if (index < _peopleResults.length) {
            final person = _peopleResults[index];
            return PersonSearchResultCard(
              person: person,
              onTap: () => _openPerson(person),
            );
          }
          final result = _results[index - _peopleResults.length];
          final memory = _memories.firstWhere(
            (memory) => memory.id == result.memoryId,
          );
          return SearchResultCard(
            result: result,
            onTap: () => _openDetails(memory),
            onDelete: () => _deleteMemory(memory),
          );
        }
        final memory = _filtered[index];
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            hoverColor: AppColors.primary.withValues(alpha: 0.055),
            onTap: () => _openDetails(memory),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    backgroundColor: AppColors.primarySoft,
                    child: Icon(AppIcons.classification(memory.classification)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(memory.title,
                            style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 4),
                        Text([
                          memory.classification.label,
                          if (memory.description?.isNotEmpty == true)
                            memory.description!,
                          if (memory.date?.isNotEmpty == true) memory.date!,
                          if (memory.time?.isNotEmpty == true) memory.time!,
                        ].join(' · ')),
                        if (memory.people.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: memory.people
                                .map((person) => Chip(label: Text(person)))
                                .toList(),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Tooltip(
                    message: 'Izbriši spomin',
                    child: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      color: AppColors.textMuted,
                      onPressed: () => _deleteMemory(memory),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _openDetails(MemoryItem memory) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MemoryDetailScreen(memory: memory),
      ),
    );
  }

  void _openPerson(EntityNode person) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PersonDetailScreen(person: person),
      ),
    );
  }
}

class PersonSearchResultCard extends StatelessWidget {
  const PersonSearchResultCard({
    super.key,
    required this.person,
    required this.onTap,
  });

  final EntityNode person;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      key: const ValueKey('person-search-result'),
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: ListTile(
        onTap: onTap,
        leading: const CircleAvatar(child: Icon(Icons.person_outline)),
        title: Text(person.displayName),
        subtitle: Text('${person.mentionCount} povezanih spominov'),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}

Future<bool> confirmMemoryDeletion(BuildContext context, String title) async {
  return await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Izbriši spomin'),
          content: Text("Ali želiš izbrisati '$title'?"),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Prekliči'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Izbriši'),
            ),
          ],
        ),
      ) ??
      false;
}

class SearchSuggestions extends StatelessWidget {
  const SearchSuggestions({super.key, required this.onSelected});

  static const suggestions = [
    'Kaj vem o Ani?',
    'Kaj moram kupiti?',
    'Prihajajoči dogodki',
    'Moji osebni spomini',
  ];

  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Predlogi za iskanje',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: suggestions
                .map(
                  (suggestion) => ActionChip(
                    label: Text(suggestion),
                    onPressed: () => onSelected(suggestion),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}

class SearchResultCard extends StatelessWidget {
  const SearchResultCard({
    super.key,
    required this.result,
    required this.onTap,
    required this.onDelete,
  });

  final SearchResult result;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final dateTime = [
      if (result.date?.isNotEmpty ?? false) result.date!,
      if (result.time?.isNotEmpty ?? false) result.time!,
    ].join(' · ');
    final reasons = [...result.matchedEntities, ...result.matchedTerms];
    final reasonText = reasons.isEmpty
        ? Classification.fromValue(result.type).label
        : reasons.join(', ');

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: ListTile(
        onTap: onTap,
        leading: const CircleAvatar(child: Icon(Icons.manage_search)),
        title: Text(result.title),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(result.snippet),
            const SizedBox(height: 4),
            Text(Classification.fromValue(result.type).label),
            if (dateTime.isNotEmpty) Text(dateTime),
            if (result.matchedEntities.isNotEmpty)
              Wrap(
                spacing: 6,
                children: result.matchedEntities
                    .map((entity) => Chip(label: Text(entity)))
                    .toList(),
              ),
            Text(
              'Ujemanje: $reasonText',
              style: Theme.of(context).textTheme.labelMedium,
            ),
          ],
        ),
        trailing: IconButton(
          tooltip: 'Izbriši spomin',
          icon: const Icon(Icons.delete_outline),
          color: AppColors.textMuted,
          onPressed: onDelete,
        ),
      ),
    );
  }
}
